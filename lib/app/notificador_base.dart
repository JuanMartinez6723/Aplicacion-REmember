/// Avisos del navegador (Notification API). Es una interfaz para que las
/// pruebas y las plataformas sin navegador usen una versión que no hace nada.
abstract class Notificador {
  /// `true` si la plataforma puede mostrar notificaciones del sistema.
  bool get disponible;

  /// 'granted', 'denied' o 'default' (todavía no se ha pedido permiso).
  String get permiso;

  /// Pide permiso a la persona y devuelve el estado resultante.
  Future<String> pedirPermiso();

  /// Muestra una notificación. [etiqueta] evita repetir la misma.
  void mostrar(String titulo, String cuerpo, String etiqueta);
}

/// No hace nada: se usa fuera del navegador.
class NotificadorNulo implements Notificador {
  const NotificadorNulo();

  @override
  bool get disponible => false;

  @override
  String get permiso => 'denied';

  @override
  Future<String> pedirPermiso() async => 'denied';

  @override
  void mostrar(String titulo, String cuerpo, String etiqueta) {}
}
