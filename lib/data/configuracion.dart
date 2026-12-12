/// Valores de configuración de Supabase.
///
/// No se escriben en el código ni se suben al repositorio: se entregan al
/// ejecutar con `--dart-define-from-file=env.json` (ver `env.example.json`).
class ConfiguracionSupabase {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String clave = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get estaCompleta => url.isNotEmpty && clave.isNotEmpty;

  static const String instrucciones =
      'Falta la configuración de Supabase. Copia env.example.json como '
      'env.json, completa SUPABASE_URL y SUPABASE_ANON_KEY y ejecuta con '
      '--dart-define-from-file=env.json.';
}
