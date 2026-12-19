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

/// Qué tanto insiste la aplicación con una entrega. Cada nivel define cuándo se
/// avisa (ver `recordatorios.dart`).
enum NivelRecordatorio {
  suave('suave', 'Suave', '3 días y 1 día antes'),
  normal('normal', 'Normal', '7, 3 y 1 día y 3 horas antes'),
  intensivo(
    'intensivo',
    'Intensivo',
    'a diario en la última semana y cada pocas horas el último día, '
        'sin avisar en horas de descanso',
  );

  const NivelRecordatorio(this.valor, this.etiqueta, this.descripcion);

  /// Texto con el que se guarda en la base de datos.
  final String valor;

  /// Texto que se muestra en la interfaz.
  final String etiqueta;

  /// Cuándo avisa, en lenguaje simple.
  final String descripcion;

  /// Convierte el texto guardado. Si llega algo desconocido (o nada) se usa
  /// [normal].
  static NivelRecordatorio desde(String? valor) {
    for (final nivel in values) {
      if (nivel.valor == valor) return nivel;
    }
    return normal;
  }
}

/// Una entrega (tarea, taller, parcial...) que pertenece a una materia.
class Entrega {
  /// Máximo de caracteres de la descripción opcional.
  static const int maxDescripcion = 500;

  /// Rango permitido para las horas estimadas de trabajo.
  static const int minHorasEstimadas = 1;
  static const int maxHorasEstimadas = 80;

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

  /// Horas de trabajo que la persona calcula que necesita. `null` si no las
  /// estimó (sin este dato no se pueden sugerir bloques de estudio).
  final int? horasEstimadas;

  /// Con qué frecuencia se le recuerda esta entrega.
  final NivelRecordatorio nivelRecordatorio;

  const Entrega({
    required this.id,
    required this.materiaId,
    required this.titulo,
    required this.fechaLimite,
    this.completada = false,
    this.descripcion,
    this.importancia = Importancia.media,
    this.completadaEn,
    this.horasEstimadas,
    this.nivelRecordatorio = NivelRecordatorio.normal,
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
    int? horasEstimadas,
    bool cambiarHorasEstimadas = false,
    NivelRecordatorio? nivelRecordatorio,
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
      horasEstimadas: cambiarHorasEstimadas
          ? horasEstimadas
          : this.horasEstimadas,
      nivelRecordatorio: nivelRecordatorio ?? this.nivelRecordatorio,
    );
  }
}

/// Una clase del horario semanal de una materia (por ejemplo, los lunes de
/// 8:00 a 10:00). Las horas se guardan como minutos desde la medianoche.
class HorarioClase {
  final String id;
  final String materiaId;

  /// 1 = lunes ... 7 = domingo (igual que `DateTime.weekday`).
  final int diaSemana;
  final int inicioMin;
  final int finMin;

  const HorarioClase({
    required this.id,
    required this.materiaId,
    required this.diaSemana,
    required this.inicioMin,
    required this.finMin,
  });

  /// El horario de esta clase el día [dia] (solo se usa la fecha).
  ({DateTime inicio, DateTime fin}) en(DateTime dia) {
    final base = DateTime(dia.year, dia.month, dia.day);
    return (
      inicio: base.add(Duration(minutes: inicioMin)),
      fin: base.add(Duration(minutes: finMin)),
    );
  }
}

/// Un rato reservado para trabajar en una o varias entregas a la vez.
class BloqueEstudio {
  final String id;

  /// Entregas a las que se dedica el bloque (al menos una). Si son varias,
  /// la duración del bloque se reparte en partes iguales entre ellas.
  final List<String> entregaIds;
  final DateTime inicio;
  final DateTime fin;

  const BloqueEstudio({
    required this.id,
    required this.entregaIds,
    required this.inicio,
    required this.fin,
  });

  Duration get duracion => fin.difference(inicio);

  /// La parte de la duración que le toca a cada entrega del bloque.
  Duration get duracionPorEntrega => entregaIds.isEmpty
      ? Duration.zero
      : Duration(microseconds: duracion.inMicroseconds ~/ entregaIds.length);

  BloqueEstudio copiarCon({
    List<String>? entregaIds,
    DateTime? inicio,
    DateTime? fin,
  }) {
    return BloqueEstudio(
      id: id,
      entregaIds: entregaIds ?? this.entregaIds,
      inicio: inicio ?? this.inicio,
      fin: fin ?? this.fin,
    );
  }
}
