/// Fuente de la fecha y hora actuales.
///
/// La lógica de negocio recibe un [Reloj] en vez de llamar directamente a
/// `DateTime.now()`. Así las pruebas pueden fijar la hora y repetirse siempre
/// igual (ver docs/decisiones.md, decisión D2).
abstract class Reloj {
  DateTime ahora();
}

/// Reloj real, usado por la aplicación.
class RelojSistema implements Reloj {
  const RelojSistema();

  @override
  DateTime ahora() => DateTime.now();
}

/// Reloj controlable, usado en las pruebas.
class RelojFijo implements Reloj {
  DateTime _ahora;

  RelojFijo(this._ahora);

  @override
  DateTime ahora() => _ahora;

  void avanzarA(DateTime nuevoMomento) {
    _ahora = nuevoMomento;
  }
}
