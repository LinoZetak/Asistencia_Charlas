# Sistema de Control de Asistencia a Charlas — UNSAAC

**Práctica Calificada 01 · Desarrollo de Software II**
Escuela Profesional de Ingeniería Informática y de Sistemas — UNSAAC

**Autor:** Lino Zeynt Huaracallo Arenas

Aplicación móvil en Flutter (Android/iOS) para registrar la asistencia de los estudiantes de pregrado al ciclo de charlas de Ciencias de la Computación. El estudiante escanea un **QR dinámico**, o sube un comprobante, y la app funciona **sin Internet**: guarda los registros localmente y los sincroniza cuando vuelve la conexión.

---

## Funcionalidades

### Administrador / Ponente
| Función | Dónde |
|---|---|
| Inicio de sesión seguro (Supabase Auth) | Login |
| Crear, modificar y visualizar charlas | Botón **Nueva charla** · detalle → ✏️ |
| **Carga masiva por CSV**: desde un archivo del teléfono o desde el `charlas_cc_unsaac.csv` incluido | Ícono ⬆️ de la barra superior |
| **QR dinámico**: firmado con HMAC-SHA256 y regenerado cada 30 s | Detalle → *Mostrar QR de asistencia* |
| Reporte de asistentes y **validación de comprobantes** (ver foto/PDF, validar o rechazar **indicando el motivo**) | Detalle → *Asistentes y comprobantes* |
| **Exportar reporte** de asistentes a CSV (se abre en Excel) | *Asistentes* → ícono ⬇️ |
| Bandeja **Por revisar**: todos los comprobantes pendientes de todas las charlas, con contador que se actualiza en tiempo real | Ícono 🔔 de la barra superior |
| **Buscar estudiante** por código o nombre (sin importar tildes) y ver su **ficha**: horas validadas y estado en cada charla del ciclo (asistió, en revisión, rechazado, no asistió, próxima) | Ícono 👤🔍 de la barra superior |
| **Aviso de feriados**: al crear, editar o importar una charla en un feriado nacional (p. ej. 8 de diciembre) se muestra una advertencia | Formulario · resultado de la importación · detalle |

### Estudiante
| Función | Dónde |
|---|---|
| Registro con **código universitario** y datos personales; inicio de sesión | Login → *Regístrate* |
| Catálogo con búsqueda y **filtros por fecha, área y ponente** | Pestaña *Charlas* |
| Marcar asistencia **escaneando el QR** con la cámara | Botón *Escanear QR* |
| Marcar asistencia **subiendo una foto o un PDF** (contingencia) | Detalle → *Subir comprobante* |
| **Historial**: horas acumuladas y estado de cada asistencia (validado / en revisión / rechazado / sin sincronizar), con el **motivo** si fue rechazada | Pestaña *Historial* |
| **Certificado de participación en PDF** de cada charla validada (con código de verificación; se genera sin Internet) | *Historial* → **Certificado** |

### Offline first
- El catálogo se precarga desde `assets/charlas_cc_unsaac.csv` en SQLite al primer arranque, así que funciona sin red desde el primer uso.
- Cada asistencia se guarda primero en **SQLite** con `sync_status = pendiente`, y los comprobantes se copian a la carpeta privada de la app.
- `SyncController` escucha la conectividad (`connectivity_plus`). Al recuperar la red envía la cola al servidor y descarga el estado de validación. También se puede sincronizar a mano: deslizar hacia abajo para refrescar o usar el menú de perfil.
- Una franja superior indica si no hay conexión y cuántas asistencias faltan sincronizar.
- La firma del QR se valida **en el servidor** (función `registrar_asistencia_qr`), usando la hora en que se escaneó. Por eso un QR escaneado sin Internet se valida correctamente cuando se sincroniza más tarde.

---

## Arquitectura

**Clean Architecture** organizada por *features*, con tres capas en cada una y **Riverpod** como gestor de estado e inyección de dependencias.

```
lib/
├── main.dart                 # Inicializa Supabase, SQLite y ProviderScope
├── app.dart                  # MaterialApp.router, tema, localización es-PE
├── core/
│   ├── config/               # Credenciales de Supabase
│   ├── database/             # AppDatabase (sqflite): charlas, asistencias, meta
│   ├── errors/               # AppException + mensajes legibles
│   ├── router/               # go_router con protección por rol
│   ├── theme/                # Material 3, claro/oscuro
│   ├── utils/                # QrToken (HMAC), formatos de fecha
│   ├── widgets/              # Banner de conexión/sincronización
│   └── providers.dart        # DB, cliente Supabase, conectividad
└── features/
    ├── auth/        ┐
    ├── charlas/     ├── domain/       entidades, repositorios (contratos), casos de uso
    ├── asistencia/  │   data/         modelos, datasources (local SQLite / remoto REST / CSV), repos impl
    │                ┘   presentation/ providers (Riverpod), páginas, widgets
    ├── estudiantes/          # Buscador y ficha del estudiante (admin)
    ├── feriados/             # API externa Nager.Date
    ├── sync/                 # SyncController (cola offline)
    └── home/                 # Pantallas principales por rol
```

- **domain** no depende de Flutter ni de Supabase.
- **data** implementa los contratos del dominio. Por ejemplo, `CharlaRepositoryImpl` combina `CharlaLocalDataSource` (SQLite), `CharlaRemoteDataSource` (API REST/JSON de Supabase) y `CharlaCsvDataSource` (parsing CSV).
- **presentation** solo conoce el dominio a través de los providers.

### Backend: Supabase
- **PostgreSQL + API REST (PostgREST, JSON)** con las tablas `profiles`, `charlas`, `charla_secretos` y `asistencias`.
- **Auth**: el código universitario se convierte en `<código>@unsaac.edu.pe`.
- **Storage**: bucket privado `comprobantes/<uid>/<id>.<ext>`.
- **RLS**: el estudiante solo ve sus propias asistencias, el secreto de cada QR solo lo lee el administrador, y el rol `admin` solo se asigna desde SQL.
- **Funciones RPC**: `registrar_asistencia_qr` (valida la firma HMAC y la vigencia) y `registrar_asistencia_comprobante`.
- **Realtime**: la tabla `asistencias` está en la publicación `supabase_realtime`; el contador 🔔 del admin se actualiza al instante cuando llega un comprobante (respetando RLS).

### API externa: Nager.Date (feriados del Perú)
- `GET https://date.nager.at/api/v3/PublicHolidays/{año}/PE` devuelve JSON. Es pública y no necesita clave.
- Se consume con el paquete `http` en `features/feriados/data/datasources/feriado_remote_datasource.dart` y se mapea con `FeriadoModel.fromJson`. Se descartan los feriados regionales (`global: false`).
- La lista de cada año se guarda en SQLite (tabla `meta`), así que se descarga una sola vez y también funciona sin Internet. Si no hay red ni caché, simplemente no se muestra el aviso.

### Seguridad del QR
```
QR = {"app":"asis-unsaac", "c": charlaId, "t": ventana, "h": HMAC_SHA256(secret, "charlaId|ventana")}
ventana = (epoch_segundos - desfase) / 30   // desfase = segundo de apertura % 30
```
El ciclo de 30 s empieza al abrir la pantalla del QR, así que el contador siempre arranca en 30. Como el desfase es menor a 30 s, la ventana difiere a lo sumo en 1 de la del servidor, que acepta ±2.
El secreto nunca llega al teléfono del estudiante. Una foto del QR compartida por chat deja de servir en aproximadamente 1 minuto.

---

## Paquetes utilizados

| Paquete | Uso |
|---|---|
| `flutter_riverpod` | Gestión de estado e inyección de dependencias |
| `go_router` | Navegación y protección de rutas por rol |
| `supabase_flutter` | Auth, API REST, Storage |
| `sqflite`, `path`, `path_provider` | Persistencia local y archivos offline |
| `connectivity_plus` | Detección de red para sincronizar |
| `csv` | Parsing del catálogo CSV |
| `mobile_scanner` | Lectura de QR con la cámara |
| `qr_flutter` | Generación del QR |
| `crypto` | HMAC-SHA256 |
| `image_picker`, `file_picker` | Foto o PDF de comprobante; importar CSV |
| `url_launcher` | Abrir comprobantes PDF |
| `http` | Consumo de la API REST de feriados (Nager.Date) |
| `pdf` | Certificados de participación |
| `flutter_launcher_icons` (dev) | Ícono de la app en Android, iOS y web |
| `intl`, `flutter_localizations` | Fechas y textos en español |
| `uuid` | IDs generados en el dispositivo (sincronización idempotente) |

---

## Configuración y ejecución

### Requisitos
- Flutter estable (probado con **Flutter 3.47.7 / Dart 3.13.5**)
- Android Studio o el SDK de Android, y un teléfono Android con *Depuración USB* activada (o un emulador con cámara)
- Una cuenta gratuita en [supabase.com](https://supabase.com)

### 1. Crear el backend en Supabase
1. Crea un proyecto nuevo en Supabase.
2. Ve a **SQL Editor → New query**, pega todo el contenido de [`supabase/schema.sql`](supabase/schema.sql) y presiona **Run**. El script se puede volver a ejecutar sin perder datos: así se aplican las actualizaciones del esquema.
3. En **Authentication → Sign In / Providers → Email**, desactiva **Confirm email**. Los correos `@unsaac.edu.pe` generados a partir del código no reciben mensajes.
4. Crea el administrador:
   - En **Authentication → Users → Add user → Create new user**, ingresa un correo (p. ej. `docente@unsaac.edu.pe`) y una contraseña, y marca *Auto Confirm User*.
   - En el **SQL Editor**, ejecuta:
     ```sql
     update public.profiles set rol = 'admin', nombres = 'Docente', apellidos = 'EPIIS'
     where email = 'docente@unsaac.edu.pe';
     ```
5. En **Project Settings → API Keys**, copia la **Project URL** y la **Publishable key**.

### 2. Configurar la app
Edita `lib/core/config/supabase_config.dart` con tu URL y tu clave, o pásalas al ejecutar:
```bash
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_xxxx
```

### 3. Ejecutar
```bash
flutter pub get
flutter run              # con el teléfono conectado por USB
flutter test             # pruebas unitarias (CSV, QR, feriados, certificado, Realtime)
flutter build apk        # genera build/app/outputs/flutter-apk/app-release.apk
```

### 4. Primer uso
1. Inicia sesión como **administrador** y pulsa ⬆️ → **Importar charlas_cc_unsaac.csv** para subir el catálogo al servidor.
2. En otro teléfono, o tras cerrar sesión, **regístrate como estudiante** con un código de 6 dígitos.
3. El administrador abre una charla → **Mostrar QR**. El estudiante pulsa **Escanear QR**.
4. Para probar el modo offline, activa el modo avión en el teléfono del estudiante y escanea. La asistencia queda *Sin sincronizar*; al desactivar el modo avión se sincroniza sola y pasa a *Validado*.

---

## Formato del CSV (`assets/charlas_cc_unsaac.csv`)
```csv
id,titulo,ponente,area,fecha,hora_inicio,duracion_horas,lugar,descripcion
CC-001,Introducción a los Modelos de Lenguaje Grandes,Dr. Ricardo Quispe Mamani,Inteligencia Artificial,2026-11-20,10:00,2,Paraninfo Universitario,...
```
- La cabecera es obligatoria y las columnas pueden ir en cualquier orden. `descripcion` es opcional.
- Se aceptan los separadores `,` y `;`, además del BOM que agrega Excel.
- Las filas con errores se informan (p. ej. "Fila 4: fecha inválida") sin descartar las filas válidas.
- Si se reimporta un `id` que ya existe, la charla se actualiza (upsert).
