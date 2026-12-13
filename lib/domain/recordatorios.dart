import 'modelos.dart';

/// Horas de descanso: el nivel intensivo no avisa entre las 22:00 y las 07:00.
const int horaDescansoInicio = 22;
const int horaDescansoFin = 7;

/// Hora del aviso diario del nivel intensivo.
const int horaAvisoDiario = 8;

/// Cada cuántas horas avisa el nivel intensivo durante el último día.
const int horasEntreAvisosUltimoDia = 3;

/// `true` si [momento] cae en horas de descanso.
bool enHorasDeDescanso(DateTime momento) =>
    momento.hour >= horaDescansoInicio || momento.hour < horaDescansoFin;

/// Momentos en que la aplicación avisa de una entrega, de más antiguo a más
/// reciente, según su nivel de recordatorio.
///
/// - suave: 3 días y 1 día antes.
/// - normal: 7, 3 y 1 día y 3 horas antes.
/// - intensivo: un aviso diario (a las 08:00) en la última semana y uno cada
///   3 horas durante el último día, sin avisar en horas de descanso.
List<DateTime> momentosDeAviso(Entrega entrega) {
  final limite = entrega.fechaLimite;
  final momentos = <DateTime>[];
  switch (entrega.nivelRecordatorio) {
    case NivelRecordatorio.suave:
      momentos
        ..add(limite.subtract(const Duration(days: 3)))
        ..add(limite.subtract(const Duration(days: 1)));
    case NivelRecordatorio.normal:
      momentos
        ..add(limite.subtract(const Duration(days: 7)))
        ..add(limite.subtract(const Duration(days: 3)))
        ..add(limite.subtract(const Duration(days: 1)))
        ..add(limite.subtract(const Duration(hours: 3)));
    case NivelRecordatorio.intensivo:
      final ultimoDia = limite.subtract(const Duration(days: 1));
      for (var d = 7; d >= 1; d--) {
        final dia = DateTime(limite.year, limite.month, limite.day - d);
        final aviso = DateTime(dia.year, dia.month, dia.day, horaAvisoDiario);
        // El aviso diario solo vale si queda antes del último día.
        if (aviso.isBefore(ultimoDia)) momentos.add(aviso);
      }
      for (var h = 24; h > 0; h -= horasEntreAvisosUltimoDia) {
        final aviso = limite.subtract(Duration(hours: h));
        if (!enHorasDeDescanso(aviso)) momentos.add(aviso);
      }
  }
  momentos.sort();
  return momentos;
}

/// El aviso más reciente que ya toca mostrar de [entrega], o `null` si todavía
/// no toca, si ya se completó o si la fecha límite ya pasó.
DateTime? avisoVigente(Entrega entrega, DateTime ahora) {
  if (entrega.completada || !entrega.fechaLimite.isAfter(ahora)) return null;
  DateTime? vigente;
  for (final momento in momentosDeAviso(entrega)) {
    if (!momento.isAfter(ahora)) vigente = momento;
  }
  return vigente;
}

/// Entregas que tienen un aviso vigente, la más cercana primero.
List<Entrega> entregasConAviso(Iterable<Entrega> entregas, DateTime ahora) {
  final lista = entregas.where((e) => avisoVigente(e, ahora) != null).toList();
  lista.sort((a, b) => a.fechaLimite.compareTo(b.fechaLimite));
  return lista;
}

/// Texto corto del aviso, por ejemplo "Vence en 3 horas".
String textoDeAviso(Entrega entrega, DateTime ahora) {
  final falta = entrega.fechaLimite.difference(ahora);
  if (falta.inHours < 1) return 'Vence en ${falta.inMinutes.clamp(1, 59)} min';
  if (falta.inHours < 24) {
    final h = falta.inHours;
    return 'Vence en $h ${h == 1 ? 'hora' : 'horas'}';
  }
  final d = falta.inDays;
  return 'Vence en $d ${d == 1 ? 'día' : 'días'}';
}
