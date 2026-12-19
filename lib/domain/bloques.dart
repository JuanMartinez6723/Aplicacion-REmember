import 'modelos.dart';
import 'recordatorios.dart';

/// Duración máxima de un bloque sugerido.
const Duration duracionMaxBloque = Duration(hours: 2);

/// Duración mínima de un bloque sugerido (huecos más cortos se ignoran).
const Duration duracionMinBloque = Duration(minutes: 30);

/// Hora corta de un momento, por ejemplo "9:30".
String horaCorta(DateTime t) => _hora(t.hour * 60 + t.minute);

String _hora(int minutos) {
  final h = minutos ~/ 60;
  final m = (minutos % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

/// Texto de una clase, por ejemplo "8:00 a 10:00".
String rangoDeClase(HorarioClase c) =>
    '${_hora(c.inicioMin)} a ${_hora(c.finMin)}';

/// Dos rangos se cruzan solo si se pisan; si uno empieza justo cuando el otro
/// termina, no se cruzan.
bool seCruzan(DateTime ini1, DateTime fin1, DateTime ini2, DateTime fin2) =>
    ini1.isBefore(fin2) && ini2.isBefore(fin1);

/// La clase con la que se cruza el rango, o `null` si no se cruza con ninguna.
HorarioClase? claseQueSeCruza(
  DateTime inicio,
  DateTime fin,
  Iterable<HorarioClase> clases,
) {
  var dia = DateTime(inicio.year, inicio.month, inicio.day);
  final ultimo = DateTime(fin.year, fin.month, fin.day);
  while (!dia.isAfter(ultimo)) {
    for (final clase in clases) {
      if (clase.diaSemana != dia.weekday) continue;
      final r = clase.en(dia);
      if (seCruzan(inicio, fin, r.inicio, r.fin)) return clase;
    }
    dia = DateTime(dia.year, dia.month, dia.day + 1);
  }
  return null;
}

/// El bloque con el que se cruza el rango, o `null`.
BloqueEstudio? bloqueQueSeCruza(
  DateTime inicio,
  DateTime fin,
  Iterable<BloqueEstudio> bloques,
) {
  for (final b in bloques) {
    if (seCruzan(inicio, fin, b.inicio, b.fin)) return b;
  }
  return null;
}

/// Tiempo que ya tienen reservado los bloques para una entrega. Un bloque
/// compartido reparte su duración entre sus entregas.
Duration horasCubiertas(String entregaId, Iterable<BloqueEstudio> bloques) {
  var total = Duration.zero;
  for (final b in bloques) {
    if (b.entregaIds.contains(entregaId)) total += b.duracionPorEntrega;
  }
  return total;
}

/// Horas que aún faltan por reservar para una entrega (0 si no estimó horas
/// o ya están cubiertas).
Duration horasPorCubrir(Entrega entrega, Iterable<BloqueEstudio> bloques) {
  final horas = entrega.horasEstimadas;
  if (horas == null) return Duration.zero;
  final falta = Duration(hours: horas) - horasCubiertas(entrega.id, bloques);
  return falta > Duration.zero ? falta : Duration.zero;
}

/// Propuesta de bloques de estudio en los huecos libres entre [ahora] y la
/// fecha límite. Evita clases, bloques ya guardados y horas de descanso.
///
/// Cubre las horas estimadas que todavía no tienen bloque, con bloques de
/// hasta 2 horas. Recorre el tiempo hacia adelante desde [ahora], así que
/// propone primero lo más cercano. Devuelve lista vacía si no hay horas
/// estimadas o ya están cubiertas.
List<({DateTime inicio, DateTime fin})> calcularBloques({
  required Entrega entrega,
  required DateTime ahora,
  required Iterable<HorarioClase> clases,
  required Iterable<BloqueEstudio> bloquesExistentes,
  Duration? porCubrir,
}) {
  if (entrega.completada) return const [];
  // Con [porCubrir] se reserva ese tiempo (por ejemplo, la suma de varias
  // entregas que comparten bloques); si no, lo que falte de esta entrega.
  var pendiente = porCubrir ?? horasPorCubrir(entrega, bloquesExistentes);
  if (pendiente <= Duration.zero) return const [];

  // Ocupado: clases + todos los bloques (de cualquier entrega) + propuestos.
  final ocupados = <({DateTime inicio, DateTime fin})>[
    for (final b in bloquesExistentes) (inicio: b.inicio, fin: b.fin),
  ];
  final resultado = <({DateTime inicio, DateTime fin})>[];
  final limite = entrega.fechaLimite;

  // Se avanza en pasos de 30 minutos desde el siguiente cuarto de hora.
  var cursor = _redondear(ahora);
  const paso = Duration(minutes: 30);
  while (pendiente > Duration.zero && cursor.isBefore(limite)) {
    if (enHorasDeDescanso(cursor)) {
      cursor = cursor.add(paso);
      continue;
    }
    // Extiende el bloque mientras el hueco siga libre.
    var fin = cursor;
    final tope = pendiente < duracionMaxBloque ? pendiente : duracionMaxBloque;
    while (fin.difference(cursor) < tope) {
      final siguiente = fin.add(paso);
      if (siguiente.isAfter(limite) ||
          enHorasDeDescanso(fin) ||
          claseQueSeCruza(fin, siguiente, clases) != null ||
          ocupados.any((o) => seCruzan(fin, siguiente, o.inicio, o.fin))) {
        break;
      }
      fin = siguiente;
    }
    if (fin.difference(cursor) >= duracionMinBloque ||
        (fin != cursor && fin.difference(cursor) >= pendiente)) {
      resultado.add((inicio: cursor, fin: fin));
      ocupados.add((inicio: cursor, fin: fin));
      pendiente -= fin.difference(cursor);
      cursor = fin;
    } else {
      cursor = cursor.add(paso);
    }
  }
  return resultado;
}

DateTime _redondear(DateTime t) {
  final base = DateTime(t.year, t.month, t.day, t.hour);
  if (t.isAtSameMomentAs(base)) return base;
  return t.minute <= 30
      ? base.add(const Duration(minutes: 30))
      : base.add(const Duration(hours: 1));
}

/// Orden en que se sugieren bloques cuando hay varias entregas: la fecha
/// límite más cercana primero.
List<Entrega> ordenarPorCercania(Iterable<Entrega> entregas) {
  final lista = entregas.where((e) => !e.completada).toList();
  lista.sort((a, b) => a.fechaLimite.compareTo(b.fechaLimite));
  return lista;
}
