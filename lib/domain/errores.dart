/// Se lanza cuando una acción no está permitida por una regla de negocio o
/// cuando un dato ingresado debe corregirse. El [mensaje] está pensado para
/// mostrarse tal cual a la persona usuaria.
class ReglaDeNegocioException implements Exception {
  final String mensaje;

  const ReglaDeNegocioException(this.mensaje);

  @override
  String toString() => mensaje;
}
