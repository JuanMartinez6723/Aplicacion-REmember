/// Valores de configuración de Supabase.
///
/// No se escriben en el código ni se suben al repositorio: se entregan al
/// ejecutar con `--dart-define-from-file=env.json` (ver `env.example.json`).
///
/// Ojo: mantenerlos fuera del repositorio no "oculta" la clave. Al compilar,
/// estos valores quedan incorporados en la aplicación y cualquiera puede
/// extraerlos, así que [clave] (la clave anon/publicable) debe tratarse como
/// pública. La protección de los datos no depende de que sea secreta sino de
/// las políticas RLS de la base (ver `supabase/schema.sql` y la decisión D4 en
/// `docs/decisiones.md`: en esta versión esas políticas son abiertas para el
/// rol anon; la mejora prevista es el inicio de sesión con políticas por
/// usuario). Nunca debe usarse aquí la clave `service_role`.
class ConfiguracionSupabase {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String clave = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get estaCompleta => url.isNotEmpty && clave.isNotEmpty;

  static const String instrucciones =
      'Falta la configuración de Supabase. Copia env.example.json como '
      'env.json, completa SUPABASE_URL y SUPABASE_ANON_KEY y ejecuta con '
      '--dart-define-from-file=env.json.';
}
