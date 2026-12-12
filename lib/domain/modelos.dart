/// Una materia del estudiante (por ejemplo, "Desarrollo de Software II").
class Materia {
  final String id;
  final String nombre;

  const Materia({required this.id, required this.nombre});
}

/// Una entrega (tarea, taller, parcial...) que pertenece a una materia.
class Entrega {
  final String id;
  final String materiaId;
  final String titulo;
  final DateTime fechaLimite;
  final bool completada;

  const Entrega({
    required this.id,
    required this.materiaId,
    required this.titulo,
    required this.fechaLimite,
    this.completada = false,
  });

  Entrega copiarCon({
    String? titulo,
    DateTime? fechaLimite,
    bool? completada,
  }) {
    return Entrega(
      id: id,
      materiaId: materiaId,
      titulo: titulo ?? this.titulo,
      fechaLimite: fechaLimite ?? this.fechaLimite,
      completada: completada ?? this.completada,
    );
  }
}
