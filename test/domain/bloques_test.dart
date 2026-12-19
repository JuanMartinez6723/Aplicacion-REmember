import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/domain/bloques.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/recordatorios.dart';

// 7 de diciembre de 2026 es lunes.
const lunes = DateTime.monday;
const claseLunes = HorarioClase(
  id: 'c1',
  materiaId: 'm',
  diaSemana: lunes,
  inicioMin: 8 * 60,
  finMin: 10 * 60,
);

Entrega entrega({int? horas, DateTime? limite, String id = 'e1'}) => Entrega(
  id: id,
  materiaId: 'm',
  titulo: 'Taller $id',
  fechaLimite: limite ?? DateTime(2026, 12, 8, 23, 59),
  horasEstimadas: horas,
);

Duration suma(Iterable<({DateTime inicio, DateTime fin})> bloques) =>
    bloques.fold(Duration.zero, (s, b) => s + b.fin.difference(b.inicio));

void main() {
  group('cruces', () {
    test('rangos que se tocan en un extremo no se cruzan', () {
      expect(
        seCruzan(
          DateTime(2026, 12, 7, 8),
          DateTime(2026, 12, 7, 10),
          DateTime(2026, 12, 7, 10),
          DateTime(2026, 12, 7, 11),
        ),
        isFalse,
      );
    });

    test('rangos que se pisan se cruzan', () {
      expect(
        seCruzan(
          DateTime(2026, 12, 7, 8),
          DateTime(2026, 12, 7, 10),
          DateTime(2026, 12, 7, 9),
          DateTime(2026, 12, 7, 11),
        ),
        isTrue,
      );
    });

    test('un bloque de 9:00 a 11:00 se cruza con la clase de 8:00 a 10:00', () {
      final clase = claseQueSeCruza(
        DateTime(2026, 12, 7, 9),
        DateTime(2026, 12, 7, 11),
        [claseLunes],
      );
      expect(clase, claseLunes);
      expect(rangoDeClase(clase!), '8:00 a 10:00');
    });

    test('un bloque de 10:00 a 11:00 no se cruza', () {
      expect(
        claseQueSeCruza(DateTime(2026, 12, 7, 10), DateTime(2026, 12, 7, 11), [
          claseLunes,
        ]),
        isNull,
      );
    });

    test('otro día de la semana no se cruza', () {
      expect(
        claseQueSeCruza(DateTime(2026, 12, 8, 9), DateTime(2026, 12, 8, 11), [
          claseLunes,
        ]),
        isNull,
      );
    });

    test('bloqueQueSeCruza encuentra el bloque que se pisa', () {
      final b = BloqueEstudio(
        id: 'b',
        entregaIds: ['e1'],
        inicio: DateTime(2026, 12, 7, 10),
        fin: DateTime(2026, 12, 7, 12),
      );
      expect(
        bloqueQueSeCruza(DateTime(2026, 12, 7, 11), DateTime(2026, 12, 7, 13), [
          b,
        ]),
        b,
      );
      expect(
        bloqueQueSeCruza(DateTime(2026, 12, 7, 12), DateTime(2026, 12, 7, 13), [
          b,
        ]),
        isNull,
      );
    });
  });

  group('calcularBloques', () {
    test('cubre las horas estimadas esquivando la clase', () {
      final bloques = calcularBloques(
        entrega: entrega(horas: 3),
        ahora: DateTime(2026, 12, 7, 7, 30),
        clases: [claseLunes],
        bloquesExistentes: const [],
      );
      expect(suma(bloques), const Duration(hours: 3));
      expect(bloques.first.inicio, DateTime(2026, 12, 7, 7, 30));
      for (final b in bloques) {
        expect(claseQueSeCruza(b.inicio, b.fin, [claseLunes]), isNull);
        expect(b.fin.difference(b.inicio) <= duracionMaxBloque, isTrue);
        expect(b.fin.isAfter(entrega().fechaLimite), isFalse);
      }
    });

    test('sin horas estimadas no propone nada', () {
      expect(
        calcularBloques(
          entrega: entrega(),
          ahora: DateTime(2026, 12, 7, 9),
          clases: const [],
          bloquesExistentes: const [],
        ),
        isEmpty,
      );
    });

    test('no se pasa de la fecha límite aunque falten horas', () {
      final limite = DateTime(2026, 12, 7, 12);
      final bloques = calcularBloques(
        entrega: entrega(horas: 10, limite: limite),
        ahora: DateTime(2026, 12, 7, 9),
        clases: const [],
        bloquesExistentes: const [],
      );
      expect(suma(bloques), const Duration(hours: 3));
      expect(bloques.last.fin, limite);
    });

    test('no propone bloques en horas de descanso', () {
      final bloques = calcularBloques(
        entrega: entrega(horas: 4, limite: DateTime(2026, 12, 8, 10)),
        ahora: DateTime(2026, 12, 7, 21),
        clases: const [],
        bloquesExistentes: const [],
      );
      expect(bloques, isNotEmpty);
      for (final b in bloques) {
        expect(enHorasDeDescanso(b.inicio), isFalse);
        expect(
          enHorasDeDescanso(b.fin.subtract(const Duration(minutes: 1))),
          isFalse,
        );
      }
      expect(suma(bloques), const Duration(hours: 4));
    });

    test('respeta los bloques que ya existen (de cualquier entrega)', () {
      final ocupado = BloqueEstudio(
        id: 'b',
        entregaIds: ['otra'],
        inicio: DateTime(2026, 12, 7, 10),
        fin: DateTime(2026, 12, 7, 12),
      );
      final bloques = calcularBloques(
        entrega: entrega(horas: 3),
        ahora: DateTime(2026, 12, 7, 9),
        clases: const [],
        bloquesExistentes: [ocupado],
      );
      for (final b in bloques) {
        expect(seCruzan(b.inicio, b.fin, ocupado.inicio, ocupado.fin), isFalse);
      }
      expect(suma(bloques), const Duration(hours: 3));
    });

    test('descuenta las horas que ya tienen bloque en la misma entrega', () {
      final propio = BloqueEstudio(
        id: 'b',
        entregaIds: ['e1'],
        inicio: DateTime(2026, 12, 7, 14),
        fin: DateTime(2026, 12, 7, 16),
      );
      final bloques = calcularBloques(
        entrega: entrega(horas: 3),
        ahora: DateTime(2026, 12, 7, 9),
        clases: const [],
        bloquesExistentes: [propio],
      );
      expect(suma(bloques), const Duration(hours: 1));
    });

    test('con las horas ya cubiertas no propone nada', () {
      final propio = BloqueEstudio(
        id: 'b',
        entregaIds: ['e1'],
        inicio: DateTime(2026, 12, 7, 14),
        fin: DateTime(2026, 12, 7, 16),
      );
      expect(
        calcularBloques(
          entrega: entrega(horas: 2),
          ahora: DateTime(2026, 12, 7, 9),
          clases: const [],
          bloquesExistentes: [propio],
        ),
        isEmpty,
      );
    });
  });

  test('ordenarPorCercania pone primero la fecha límite más cercana', () {
    final lista = ordenarPorCercania([
      entrega(id: 'lejos', limite: DateTime(2026, 12, 20)),
      entrega(id: 'cerca', limite: DateTime(2026, 12, 8)),
    ]);
    expect(lista.map((e) => e.id), ['cerca', 'lejos']);
  });
}
