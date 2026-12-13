const List<String> _meses = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Indica si la fecha elegida es distinta de la original, comparando hasta el
/// minuto (el selector de hora no trabaja con segundos). Sin fecha original,
/// cualquier fecha cuenta como un cambio.
bool cambioLaFecha(DateTime? original, DateTime elegida) {
  if (original == null) return true;
  DateTime hastaElMinuto(DateTime f) =>
      DateTime(f.year, f.month, f.day, f.hour, f.minute);
  return hastaElMinuto(original) != hastaElMinuto(elegida);
}

/// Fecha y hora en español corto, por ejemplo "8 dic 2026, 23:59".
String formatearFechaHora(DateTime fecha) {
  final hora = fecha.hour.toString().padLeft(2, '0');
  final minuto = fecha.minute.toString().padLeft(2, '0');
  return '${fecha.day} ${_meses[fecha.month - 1]} ${fecha.year}, $hora:$minuto';
}

/// Cuánto hace que se completó una entrega: "Completada hoy", "Completada
/// ayer" o "Completada hace N días". Se comparan los días del calendario en
/// hora local, no las horas transcurridas.
String etiquetaCompletada(DateTime completada, DateTime ahora) {
  final hecha = completada.toLocal();
  final actual = ahora.toLocal();
  final dias = DateTime.utc(
    actual.year,
    actual.month,
    actual.day,
  ).difference(DateTime.utc(hecha.year, hecha.month, hecha.day)).inDays;
  if (dias <= 0) return 'Completada hoy';
  if (dias == 1) return 'Completada ayer';
  return 'Completada hace $dias días';
}

/// Rango de un bloque, por ejemplo "7 dic 2026, 10:00 a 11:00".
String formatearRango(DateTime inicio, DateTime fin) {
  String h(DateTime t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  return '${inicio.day} ${_meses[inicio.month - 1]} ${inicio.year}, '
      '${h(inicio)} a ${h(fin)}';
}

/// Nombre del día de la semana (1 = lunes ... 7 = domingo).
String nombreDiaSemana(int dia) => const [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
][dia - 1];

/// Hora de un `TimeOfDay`-como minutos desde medianoche, por ejemplo "8:00".
String formatearMinutos(int minutos) =>
    '${minutos ~/ 60}:${(minutos % 60).toString().padLeft(2, '0')}';
