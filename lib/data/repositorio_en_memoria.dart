import '../domain/modelos.dart';
import '../domain/repositorio_entregas.dart';

/// Implementación en memoria del repositorio. Se usa en las pruebas y para
/// desarrollar las primeras funciones antes de conectar la base de datos.
class RepositorioEnMemoria implements RepositorioEntregas {
  final List<Materia> _materias = [];
  final List<Entrega> _entregas = [];
  final List<HorarioClase> _horarios = [];
  final List<BloqueEstudio> _bloques = [];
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
    final ids = _entregas
        .where((e) => e.materiaId == id)
        .map((e) => e.id)
        .toList();
    _quitarEntregasDeBloques(ids);
    _entregas.removeWhere((e) => e.materiaId == id);
    _horarios.removeWhere((h) => h.materiaId == id);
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
    int? horasEstimadas,
    NivelRecordatorio nivelRecordatorio = NivelRecordatorio.normal,
  }) async {
    final entrega = Entrega(
      id: _nuevoId(),
      materiaId: materiaId,
      titulo: titulo,
      fechaLimite: fechaLimite,
      descripcion: descripcion,
      importancia: importancia,
      horasEstimadas: horasEstimadas,
      nivelRecordatorio: nivelRecordatorio,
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
    _quitarEntregasDeBloques([id]);
  }

  @override
  Future<List<HorarioClase>> listarHorarios() async => List.of(_horarios);

  @override
  Future<HorarioClase> crearHorario({
    required String materiaId,
    required int diaSemana,
    required int inicioMin,
    required int finMin,
  }) async {
    final horario = HorarioClase(
      id: _nuevoId(),
      materiaId: materiaId,
      diaSemana: diaSemana,
      inicioMin: inicioMin,
      finMin: finMin,
    );
    _horarios.add(horario);
    return horario;
  }

  @override
  Future<void> eliminarHorario(String id) async {
    final antes = _horarios.length;
    _horarios.removeWhere((h) => h.id == id);
    if (_horarios.length == antes) {
      throw StateError('No existe el horario $id');
    }
  }

  @override
  Future<List<BloqueEstudio>> listarBloques() async => List.of(_bloques);

  @override
  Future<BloqueEstudio> crearBloque({
    required List<String> entregaIds,
    required DateTime inicio,
    required DateTime fin,
  }) async {
    final bloque = BloqueEstudio(
      id: _nuevoId(),
      entregaIds: List.of(entregaIds),
      inicio: inicio,
      fin: fin,
    );
    _bloques.add(bloque);
    return bloque;
  }

  @override
  Future<BloqueEstudio> actualizarBloque(BloqueEstudio bloque) async {
    final indice = _bloques.indexWhere((b) => b.id == bloque.id);
    if (indice == -1) {
      throw StateError('No existe el bloque ${bloque.id}');
    }
    _bloques[indice] = bloque;
    return bloque;
  }

  /// Igual que la base de datos (on delete cascade sobre el vínculo): quita
  /// las entregas de los bloques, y un bloque sin entregas queda vacío.
  void _quitarEntregasDeBloques(List<String> ids) {
    for (var i = 0; i < _bloques.length; i++) {
      final b = _bloques[i];
      if (b.entregaIds.any(ids.contains)) {
        _bloques[i] = b.copiarCon(
          entregaIds: b.entregaIds.where((e) => !ids.contains(e)).toList(),
        );
      }
    }
  }

  @override
  Future<void> eliminarBloque(String id) async {
    final antes = _bloques.length;
    _bloques.removeWhere((b) => b.id == id);
    if (_bloques.length == antes) {
      throw StateError('No existe el bloque $id');
    }
  }
}
