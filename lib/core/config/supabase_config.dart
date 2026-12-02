/// Credenciales del proyecto Supabase.
///
/// Se obtienen en: Supabase > Project Settings > API.
/// La "publishable key" (sb_publishable_...) es pública por diseño: la
/// seguridad real la dan las políticas RLS de `supabase/schema.sql`.
///
/// También pueden pasarse al compilar:
///   flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_KEY=...
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://dybhgyxiyqjratdsdwcm.supabase.co',
  );

  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_KEY',
    defaultValue: 'sb_publishable_wy_3rpI0n5X28D9QlOqp6w_hkYFbrvo',
  );

  /// Dominio usado para convertir el código universitario en correo.
  static const String dominioInstitucional = 'unsaac.edu.pe';

  static const String bucketComprobantes = 'comprobantes';
}
