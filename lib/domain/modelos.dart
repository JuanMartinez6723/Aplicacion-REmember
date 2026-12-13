/// Una materia del estudiante (por ejemplo, "Desarrollo de Software II").
class Materia {
  final String id;
  final String nombre;

  const Materia({required this.id, required this.nombre});
}

/// Qué tan importante es una entrega para la persona.
enum Importancia {
  baja('baja', 'Baja'),
  media('media', 'Media'),
  alta('alta', 'Alta');

  const Importancia(this.valor, this.etiqueta);

  /// Texto con el que se guarda en la base de datos.
  final String valor;

  /// Texto que se muestra en la interfaz.
  final String etiqueta;

  /// Convierte el texto guardado en la base. Si llega algo desconocido (o
  /// nada) se usa [media], el nivel por defecto.
  static Importancia desde(String? valor) {
    for (final nivel in values) {
      if (nivel.valor == valor) return nivel;
    }
    return media;
  }
}

/// Una entrega (tarea, taller, parcial...) que pertenece a una materia.
class Entrega {
  /// Máximo de caracteres de la descripción opcional.
  static const int maxDescripcion = 500;

  final String id;
  final String materiaId;
  final String titulo;
  final DateTime fechaLimite;
  final bool completada;

  /// Texto opcional con más detalles. `null` si la persona no escribió nada.
  final String? descripcion;
  final Importancia importancia;

  /// Momento en que se completó. `null` mientras esté pendiente.
  final DateTime? completadaEn;

  const Entrega({
    required this.id,
    required this.materiaId,
    required this.titulo,
    required this.fechaLimite,
    this.completada = false,
    this.descripcion,
    this.importancia = Importancia.media,
    this.completadaEn,
  });

  /// Copia la entrega cambiando solo lo indicado. Para dejar la descripción
  /// en blanco se usa `cambiarDescripcion: true` con `descripcion: null`.
  Entrega copiarCon({
    String? titulo,
    DateTime? fechaLimite,
    bool? completada,
    String? descripcion,
    bool cambiarDescripcion = false,
    Importancia? importancia,
    DateTime? completadaEn,
  }) {
    return Entrega(
      id: id,
      materiaId: materiaId,
      titulo: titulo ?? this.titulo,
      fechaLimite: fechaLimite ?? this.fechaLimite,
      completada: completada ?? this.completada,
      descripcion: cambiarDescripcion ? descripcion : this.descripcion,
      importancia: importancia ?? this.importancia,
      completadaEn: completadaEn ?? this.completadaEn,
    );
  }
}
