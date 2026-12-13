import 'package:flutter/foundation.dart';

import '../domain/errores.dart';
import '../domain/filtro_entregas.dart';
import '../domain/modelos.dart';
import '../domain/servicio_entregas.dart';

/// Estado de la interfaz: materias, entregas pendientes y acciones.
///
/// Las acciones devuelven `null` si salieron bien o el mensaje que se debe
/// mostrar a la persona si algo falló (regla de negocio, servicio caído...).
class ControladorEntregas extends ChangeNotifier {
  ControladorEntregas(this._servicio);

  final ServicioEntregas _servicio;

  static const String _mensajeInesperado =
      'Ocurrió un error inesperado. Inténtalo de nuevo.';

  List<Materia> _materias = const [];
  List<Entrega> _pendientes = const [];
  List<Entrega> _completadas = const [];
  FiltroEntregas _filtro = FiltroEntregas.ninguno;
  bool _cargando = false;
  String? _errorDeCarga;
  final Set<String> _completando = {};

  List<Materia> get materias => _materias;

  /// Todas las pendientes, sin filtrar, de la fecha límite más cercana a la
  /// más lejana.
  List<Entrega> get pendientes => _pendientes;

  /// Completadas en los últimos 7 días, sin filtrar, de la más reciente a la
  /// más antigua.
  List<Entrega> get completadas => _completadas;

  FiltroEntregas get filtro => _filtro;

  /// Pendientes que cumplen la búsqueda y los filtros activos.
  List<Entrega> get pendientesFiltradas => _filtro.aplicar(_pendientes, ahora);

  /// Completadas que cumplen la búsqueda y los filtros (el rango de plazo no
  /// se aplica a las completadas).
  List<Entrega> get completadasFiltradas =>
      _filtro.aplicar(_completadas, ahora, conPeriodo: false);

  /// Pendientes para el calendario: cumplen la búsqueda, la materia y la
  /// importancia (el rango de plazo no se aplica: el calendario ya es una
  /// vista por fechas).
  List<Entrega> get pendientesParaCalendario =>
      _filtro.aplicar(_pendientes, ahora, conPeriodo: false);

  /// El momento actual según el reloj de la aplicación.
  DateTime get ahora => _servicio.ahora;

  void cambiarFiltro(FiltroEntregas filtro) {
    _filtro = filtro;
    notifyListeners();
  }

  void limpiarFiltros() => cambiarFiltro(FiltroEntregas.ninguno);

  bool get cargando => _cargando;
  String? get errorDeCarga => _errorDeCarga;

  String nombreMateria(String materiaId) {
    for (final materia in _materias) {
      if (materia.id == materiaId) return materia.nombre;
    }
    return 'Materia';
  }

  String etiquetaPlazo(Entrega entrega) => _servicio.etiquetaPlazo(entrega);

  Future<void> cargar() async {
    _cargando = true;
    _errorDeCarga = null;
    notifyListeners();
    await _leer();
    _cargando = false;
    notifyListeners();
  }

  Future<(Materia?, String?)> registrarMateria(String nombre) async {
    Materia? creada;
    final error = await _intentar(() async {
      creada = await _servicio.registrarMateria(nombre);
    });
    return (creada, error);
  }

  Future<String?> renombrarMateria(String id, String nombre) {
    return _intentar(() async {
      await _servicio.renombrarMateria(id, nombre);
    });
  }

  /// R5: devuelve el mensaje de rechazo si la materia tiene pendientes. Si la
  /// materia eliminada era el filtro activo, el filtro se quita.
  Future<String?> eliminarMateria(String id) async {
    final error = await _intentar(() async {
      await _servicio.eliminarMateria(id);
    });
    if (error == null && _filtro.materiaId == id) {
      _filtro = _filtro.copiarCon(materiaId: null);
      notifyListeners();
    }
    return error;
  }

  /// Cuántas entregas pendientes tiene la materia.
  int pendientesDe(String materiaId) =>
      _pendientes.where((e) => e.materiaId == materiaId).length;

  Future<String?> registrarEntrega({
    required String materiaId,
    required String titulo,
    required DateTime fechaLimite,
    String? descripcion,
    Importancia importancia = Importancia.media,
  }) {
    return _intentar(() async {
      await _servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: titulo,
        fechaLimite: fechaLimite,
        descripcion: descripcion,
        importancia: importancia,
      );
    });
  }

  Future<String?> editarEntrega(
    String id, {
    String? titulo,
    DateTime? fechaLimite,
    String? descripcion,
    Importancia? importancia,
  }) {
    return _intentar(() async {
      await _servicio.editarEntrega(
        id,
        titulo: titulo,
        fechaLimite: fechaLimite,
        descripcion: descripcion,
        importancia: importancia,
      );
    });
  }

  Future<String?> eliminarEntrega(String id) {
    return _intentar(() async {
      await _servicio.eliminarEntrega(id);
    });
  }

  /// Indica si la entrega se está completando: la pantalla deshabilita su
  /// botón para que no se pida dos veces la misma operación.
  bool estaCompletando(String id) => _completando.contains(id);

  Future<String?> completarEntrega(String id) async {
    // Si ya hay una petición en curso para esta entrega, se ignora la repetida.
    if (!_completando.add(id)) return null;
    notifyListeners();
    try {
      return await _intentar(() async {
        await _servicio.completarEntrega(id);
      });
    } finally {
      _completando.remove(id);
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------- privados

  Future<void> _leer() async {
    try {
      _materias = await _servicio.listarMaterias();
      _pendientes = await _servicio.pendientes();
      _completadas = await _servicio.completadasRecientes();
      _errorDeCarga = null;
    } on ServicioNoDisponibleException catch (e) {
      _errorDeCarga = e.mensaje;
    } catch (_) {
      _errorDeCarga = _mensajeInesperado;
    }
  }

  Future<String?> _intentar(Future<void> Function() accion) async {
    try {
      await accion();
    } on ReglaDeNegocioException catch (e) {
      return e.mensaje;
    } on ServicioNoDisponibleException catch (e) {
      return e.mensaje;
    } catch (_) {
      return _mensajeInesperado;
    }
    await _leer();
    notifyListeners();
    return null;
  }
}
