import 'modelos.dart';

/// Contrato de almacenamiento. La lógica de negocio solo conoce esta interfaz;
/// hay una implementación en memoria (pruebas) y una con Supabase (producción).
abstract class RepositorioEntregas {
  Future<List<Materia>> listarMaterias();

  Future<Materia?> buscarMateria(String id);

  Future<Materia> crearMateria(String nombre);

  /// Cambia el nombre de una materia. Falla si la materia no existe.
  Future<Materia> renombrarMateria(String id, String nombre);

  /// Borra la materia y, con ella, todas sus entregas. Falla si no existe.
  Future<void> eliminarMateria(String id);

  Future<List<Entrega>> listarEntregas();

  Future<Entrega?> buscarEntrega(String id);

  Future<Entrega> crearEntrega({
    required String materiaId,
    required String titulo,
    required DateTime fechaLimite,
    String? descripcion,
    Importancia importancia = Importancia.media,
    int? horasEstimadas,
    NivelRecordatorio nivelRecordatorio = NivelRecordatorio.normal,
  });

  Future<Entrega> actualizarEntrega(Entrega entrega);

  /// Borra la entrega de forma permanente.
  Future<void> eliminarEntrega(String id);

  Future<List<HorarioClase>> listarHorarios();

  Future<HorarioClase> crearHorario({
    required String materiaId,
    required int diaSemana,
    required int inicioMin,
    required int finMin,
  });

  Future<void> eliminarHorario(String id);

  Future<List<BloqueEstudio>> listarBloques();

  Future<BloqueEstudio> crearBloque({
    required List<String> entregaIds,
    required DateTime inicio,
    required DateTime fin,
  });

  /// Cambia las entregas, el inicio y el fin de un bloque. Falla si no existe.
  Future<BloqueEstudio> actualizarBloque(BloqueEstudio bloque);

  Future<void> eliminarBloque(String id);
}
