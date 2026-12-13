import '../domain/modelos.dart';
import '../domain/repositorio_entregas.dart';

/// Implementación en memoria del repositorio. Se usa en las pruebas y para
/// desarrollar las primeras funciones antes de conectar la base de datos.
class RepositorioEnMemoria implements RepositorioEntregas {
  final List<Materia> _materias = [];
  final List<Entrega> _entregas = [];
  int _siguienteId = 1;

  String _nuevoId() => '${_siguienteId++}';

  @override
  Future<List<Materia>> listarMaterias() async => List.of(_materias);

  @override
  Future<Materia?> buscarMateria(String id) async {
    for (final materia in _materias) {
      if (materia.id == id) return materia;
    }
    return null;
  }

  @override
  Future<Materia> crearMateria(String nombre) async {
    final materia = Materia(id: _nuevoId(), nombre: nombre);
    _materias.add(materia);
    return materia;
  }

  @override
  Future<Materia> renombrarMateria(String id, String nombre) async {
    final indice = _materias.indexWhere((m) => m.id == id);
    if (indice == -1) {
      throw StateError('No existe la materia $id');
    }
    final renombrada = Materia(id: id, nombre: nombre);
    _materias[indice] = renombrada;
    return renombrada;
  }

  @override
  Future<void> eliminarMateria(String id) async {
    final antes = _materias.length;
    _materias.removeWhere((m) => m.id == id);
    if (_materias.length == antes) {
      throw StateError('No existe la materia $id');
    }
    // Igual que en la base de datos (on delete cascade).
    _entregas.removeWhere((e) => e.materiaId == id);
  }

  @override
  Future<List<Entrega>> listarEntregas() async => List.of(_entregas);

  @override
  Future<Entrega?> buscarEntrega(String id) async {
    for (final entrega in _entregas) {
      if (entrega.id == id) return entrega;
    }
    return null;
  }

  @override
  Future<Entrega> crearEntrega({
    required String materiaId,
    required String titulo,
    required DateTime fechaLimite,
    String? descripcion,
    Importancia importancia = Importancia.media,
  }) async {
    final entrega = Entrega(
      id: _nuevoId(),
      materiaId: materiaId,
      titulo: titulo,
      fechaLimite: fechaLimite,
      descripcion: descripcion,
      importancia: importancia,
    );
    _entregas.add(entrega);
    return entrega;
  }

  @override
  Future<Entrega> actualizarEntrega(Entrega entrega) async {
    final indice = _entregas.indexWhere((e) => e.id == entrega.id);
    if (indice == -1) {
      throw StateError('No existe la entrega ${entrega.id}');
    }
    _entregas[indice] = entrega;
    return entrega;
  }

  @override
  Future<void> eliminarEntrega(String id) async {
    final antes = _entregas.length;
    _entregas.removeWhere((e) => e.id == id);
    if (_entregas.length == antes) {
      throw StateError('No existe la entrega $id');
    }
  }
}
