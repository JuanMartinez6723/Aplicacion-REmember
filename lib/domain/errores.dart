/// Se lanza cuando una acción no está permitida por una regla de negocio o
/// cuando un dato ingresado debe corregirse. El [mensaje] está pensado para
/// mostrarse tal cual a la persona usuaria.
class ReglaDeNegocioException implements Exception {
  final String mensaje;

  const ReglaDeNegocioException(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Se lanza cuando el almacenamiento externo (Supabase) no responde: sin
/// conexión, tiempo agotado o error del servidor. El [mensaje] se puede mostrar
/// a la persona; la [causa] técnica es solo para los registros.
class ServicioNoDisponibleException implements Exception {
  final String mensaje;
  final Object? causa;

  const ServicioNoDisponibleException(this.mensaje, {this.causa});

  @override
  String toString() => mensaje;
}
