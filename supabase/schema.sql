-- =====================================================================
-- Sistema de Control de Asistencia a Charlas - UNSAAC
-- Esquema de base de datos para Supabase (PostgreSQL)
-- Ejecutar completo en: Supabase > SQL Editor > New query > Run
-- =====================================================================

create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------------
-- 1. Perfiles de usuario (vinculados a auth.users)
-- ---------------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users (id) on delete cascade,
  email      text not null,
  codigo     text,
  nombres    text not null default '',
  apellidos  text not null default '',
  rol        text not null default 'estudiante' check (rol in ('admin', 'estudiante')),
  created_at timestamptz not null default now()
);

-- Crea el perfil automáticamente al registrarse. El rol SIEMPRE es
-- 'estudiante': un administrador solo se asigna manualmente (ver final).
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, codigo, nombres, apellidos)
  values (
    new.id,
    new.email,
    new.raw_user_meta_data ->> 'codigo',
    coalesce(new.raw_user_meta_data ->> 'nombres', ''),
    coalesce(new.raw_user_meta_data ->> 'apellidos', '')
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.es_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and rol = 'admin');
$$;

-- ---------------------------------------------------------------------
-- 2. Charlas y secretos para el QR dinámico
-- ---------------------------------------------------------------------
create table if not exists public.charlas (
  id             text primary key,
  titulo         text not null,
  ponente        text not null,
  area           text not null,
  fecha          date not null,
  hora_inicio    text not null,
  duracion_horas numeric(4, 1) not null check (duracion_horas > 0),
  lugar          text not null,
  descripcion    text not null default '',
  updated_at     timestamptz not null default now()
);

-- El secreto con el que se firma el QR vive en una tabla aparte para que
-- los estudiantes NO puedan leerlo (solo administradores).
create table if not exists public.charla_secretos (
  charla_id text primary key references public.charlas (id) on delete cascade,
  secret    text not null default encode(extensions.gen_random_bytes(16), 'hex')
);

create or replace function public.crear_secreto_charla()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.charla_secretos (charla_id) values (new.id)
  on conflict (charla_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_charla_created on public.charlas;
create trigger on_charla_created
  after insert on public.charlas
  for each row execute function public.crear_secreto_charla();

-- ---------------------------------------------------------------------
-- 3. Asistencias
-- ---------------------------------------------------------------------
create table if not exists public.asistencias (
  id               uuid primary key,              -- generado en el móvil (idempotente al sincronizar)
  charla_id        text not null references public.charlas (id) on delete cascade,
  estudiante_id    uuid not null references public.profiles (id) on delete cascade,
  metodo           text not null check (metodo in ('qr', 'comprobante')),
  estado           text not null default 'pendiente' check (estado in ('pendiente', 'validado', 'rechazado')),
  comprobante_path text,
  registrado_en    timestamptz not null,
  sincronizado_en  timestamptz not null default now(),
  unique (charla_id, estudiante_id)
);

-- Motivo que escribe el administrador al rechazar un comprobante (lo ve el estudiante).
alter table public.asistencias add column if not exists motivo_rechazo text;

-- Registro por QR: la firma HMAC se valida AQUÍ, en el servidor.
-- Así el móvil puede guardar el escaneo sin Internet y validarlo después.
create or replace function public.registrar_asistencia_qr(
  p_id            uuid,
  p_charla_id     text,
  p_ventana       bigint,
  p_firma         text,
  p_registrado_en timestamptz
)
returns public.asistencias
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_secret   text;
  v_esperada text;
  v_ventana_registro bigint;
  v_row      public.asistencias;
begin
  if auth.uid() is null then
    raise exception 'No autenticado';
  end if;

  -- Reintento de una sincronización ya aplicada: devolver lo existente.
  select * into v_row from public.asistencias where id = p_id and estudiante_id = auth.uid();
  if found then
    return v_row;
  end if;

  select secret into v_secret from public.charla_secretos where charla_id = p_charla_id;
  if v_secret is null then
    raise exception 'La charla % no existe', p_charla_id;
  end if;

  v_esperada := encode(hmac(p_charla_id || '|' || p_ventana::text, v_secret, 'sha256'), 'hex');
  if v_esperada <> lower(p_firma) then
    raise exception 'QR inválido: firma incorrecta';
  end if;

  -- El QR cambia cada 30 s; se acepta una tolerancia de ±2 ventanas (~1 min).
  v_ventana_registro := floor(extract(epoch from p_registrado_en) / 30);
  if abs(v_ventana_registro - p_ventana) > 2 then
    raise exception 'QR expirado';
  end if;
  if p_registrado_en > now() + interval '5 minutes' then
    raise exception 'Fecha de registro inválida';
  end if;

  -- Si ya había una asistencia RECHAZADA para esta charla, se reemplaza.
  insert into public.asistencias (id, charla_id, estudiante_id, metodo, estado, registrado_en)
  values (p_id, p_charla_id, auth.uid(), 'qr', 'validado', p_registrado_en)
  on conflict (charla_id, estudiante_id) do update
    set id = excluded.id, metodo = 'qr', estado = 'validado', comprobante_path = null, motivo_rechazo = null,
        registrado_en = excluded.registrado_en, sincronizado_en = now()
    where asistencias.estado = 'rechazado'
  returning * into v_row;

  if v_row.id is null then
    raise exception 'Ya existe una asistencia registrada para esta charla';
  end if;
  return v_row;
end;
$$;

-- Registro por comprobante (foto / PDF ya subido a Storage): queda 'pendiente'
-- hasta que el administrador lo valide o rechace.
create or replace function public.registrar_asistencia_comprobante(
  p_id               uuid,
  p_charla_id        text,
  p_comprobante_path text,
  p_registrado_en    timestamptz
)
returns public.asistencias
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.asistencias;
begin
  if auth.uid() is null then
    raise exception 'No autenticado';
  end if;
  if split_part(p_comprobante_path, '/', 1) <> auth.uid()::text then
    raise exception 'Ruta de comprobante inválida';
  end if;

  select * into v_row from public.asistencias where id = p_id and estudiante_id = auth.uid();
  if found then
    return v_row;
  end if;

  insert into public.asistencias (id, charla_id, estudiante_id, metodo, estado, comprobante_path, registrado_en)
  values (p_id, p_charla_id, auth.uid(), 'comprobante', 'pendiente', p_comprobante_path, p_registrado_en)
  on conflict (charla_id, estudiante_id) do update
    set id = excluded.id, metodo = 'comprobante', estado = 'pendiente', motivo_rechazo = null,
        comprobante_path = excluded.comprobante_path,
        registrado_en = excluded.registrado_en, sincronizado_en = now()
    where asistencias.estado = 'rechazado'
  returning * into v_row;

  if v_row.id is null then
    raise exception 'Ya existe una asistencia registrada para esta charla';
  end if;
  return v_row;
end;
$$;

-- ---------------------------------------------------------------------
-- 4. Seguridad a nivel de filas (RLS)
-- ---------------------------------------------------------------------
alter table public.profiles        enable row level security;
alter table public.charlas         enable row level security;
alter table public.charla_secretos enable row level security;
alter table public.asistencias     enable row level security;

drop policy if exists "perfil propio o admin" on public.profiles;
create policy "perfil propio o admin" on public.profiles
  for select to authenticated using (id = auth.uid() or public.es_admin());

drop policy if exists "charlas visibles" on public.charlas;
create policy "charlas visibles" on public.charlas
  for select to authenticated using (true);

drop policy if exists "admin crea charlas" on public.charlas;
create policy "admin crea charlas" on public.charlas
  for insert to authenticated with check (public.es_admin());

drop policy if exists "admin edita charlas" on public.charlas;
create policy "admin edita charlas" on public.charlas
  for update to authenticated using (public.es_admin()) with check (public.es_admin());

drop policy if exists "solo admin lee secretos" on public.charla_secretos;
create policy "solo admin lee secretos" on public.charla_secretos
  for select to authenticated using (public.es_admin());

drop policy if exists "ver asistencias" on public.asistencias;
create policy "ver asistencias" on public.asistencias
  for select to authenticated using (estudiante_id = auth.uid() or public.es_admin());

-- No hay política INSERT: los estudiantes solo registran asistencias a través
-- de las funciones registrar_asistencia_qr / registrar_asistencia_comprobante.

drop policy if exists "admin valida asistencias" on public.asistencias;
create policy "admin valida asistencias" on public.asistencias
  for update to authenticated using (public.es_admin()) with check (public.es_admin());

-- Realtime: el admin recibe al instante los comprobantes nuevos (campana "Por revisar").
-- RLS se respeta: cada usuario solo recibe eventos de las filas que puede ver.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'asistencias'
  ) then
    alter publication supabase_realtime add table public.asistencias;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 5. Storage: bucket privado para comprobantes (fotos / PDF)
--    Ruta de cada archivo: <uid del estudiante>/<id asistencia>.<ext>
-- ---------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('comprobantes', 'comprobantes', false)
on conflict (id) do nothing;

drop policy if exists "estudiante sube su comprobante" on storage.objects;
create policy "estudiante sube su comprobante" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'comprobantes' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "estudiante actualiza su comprobante" on storage.objects;
create policy "estudiante actualiza su comprobante" on storage.objects
  for update to authenticated
  using (bucket_id = 'comprobantes' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "ver comprobantes propios o admin" on storage.objects;
create policy "ver comprobantes propios o admin" on storage.objects
  for select to authenticated
  using (bucket_id = 'comprobantes' and ((storage.foldername(name))[1] = auth.uid()::text or public.es_admin()));

-- ---------------------------------------------------------------------
-- 6. Convertir un usuario en ADMINISTRADOR / PONENTE
--    1) Crea el usuario en Authentication > Users > Add user (con email y contraseña)
--    2) Ejecuta (cambiando el correo):
--
--    update public.profiles set rol = 'admin', nombres = 'Docente', apellidos = 'UNSAAC'
--    where email = 'docente@unsaac.edu.pe';
-- ---------------------------------------------------------------------
