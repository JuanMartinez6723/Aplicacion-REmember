import 'modelos.dart';

/// Lógica de fechas del calendario mensual. Todo se calcula con fechas
/// locales (sin hora): el día de una entrega es el de su fecha límite en la
/// hora de la persona.

const List<String> nombresMeses = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

/// De lunes a domingo, como se dibujan las columnas.
const List<String> nombresDias = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// La fecha sin hora (a medianoche local). Sirve como clave de un día.
DateTime soloFecha(DateTime fecha) {
  final local = fecha.toLocal();
  return DateTime(local.year, local.month, local.day);
}

bool mismoDia(DateTime a, DateTime b) => soloFecha(a) == soloFecha(b);

/// Primer día (a medianoche) del mes de [fecha].
DateTime primerDiaDelMes(DateTime fecha) => DateTime(fecha.year, fecha.month);

/// Suma [meses] al mes de [fecha] y devuelve el primer día de ese mes.
DateTime sumarMeses(DateTime fecha, int meses) =>
    DateTime(fecha.year, fecha.month + meses);

/// "Diciembre 2026".
String tituloDelMes(DateTime mes) {
  final nombre = nombresMeses[mes.month - 1];
  return '${nombre[0].toUpperCase()}${nombre.substring(1)} ${mes.year}';
}

/// "martes, 8 de diciembre".
String descripcionDelDia(DateTime dia) {
  return '${nombresDias[dia.weekday - 1]}, ${dia.day} de '
      '${nombresMeses[dia.month - 1]}';
}

/// Los días que se dibujan para el mes de [mes]: semanas completas de lunes a
/// domingo, desde el lunes de la semana del día 1 hasta el domingo de la
/// semana del último día. Tiene entre 28 y 42 días.
List<DateTime> diasDeLaCuadricula(DateTime mes) {
  final primero = primerDiaDelMes(mes);
  final ultimo = DateTime(mes.year, mes.month + 1, 0);
  final inicio = DateTime(
    primero.year,
    primero.month,
    1 - (primero.weekday - 1),
  );
  final fin = DateTime(
    ultimo.year,
    ultimo.month,
    ultimo.day + (7 - ultimo.weekday),
  );
  final dias = <DateTime>[];
  // Se construye con el constructor de fecha (no sumando 24 horas) para que
  // los cambios de hora no corran los días.
  for (var i = 0; ; i++) {
    final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
    dias.add(dia);
    if (dia == fin) break;
  }
  return dias;
}

/// Agrupa las entregas por día de su fecha límite. Dentro de cada día van de
/// la hora más temprana a la más tardía y, con la misma hora, por título.
Map<DateTime, List<Entrega>> agruparPorDia(Iterable<Entrega> entregas) {
  final grupos = <DateTime, List<Entrega>>{};
  for (final entrega in entregas) {
    grupos.putIfAbsent(soloFecha(entrega.fechaLimite), () => []).add(entrega);
  }
  for (final lista in grupos.values) {
    lista.sort((a, b) {
      final porHora = a.fechaLimite.compareTo(b.fechaLimite);
      if (porHora != 0) return porHora;
      return a.titulo.toLowerCase().compareTo(b.titulo.toLowerCase());
    });
  }
  return grupos;
}
