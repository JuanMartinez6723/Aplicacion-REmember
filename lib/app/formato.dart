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
  final dias = DateTime.utc(actual.year, actual.month, actual.day)
      .difference(DateTime.utc(hecha.year, hecha.month, hecha.day))
      .inDays;
  if (dias <= 0) return 'Completada hoy';
  if (dias == 1) return 'Completada ayer';
  return 'Completada hace $dias días';
}
