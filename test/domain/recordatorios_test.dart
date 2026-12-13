import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/recordatorios.dart';

Entrega entrega(
  NivelRecordatorio nivel, {
  DateTime? limite,
  bool completada = false,
}) {
  return Entrega(
    id: '1',
    materiaId: 'm',
    titulo: 'Taller',
    fechaLimite: limite ?? DateTime(2026, 12, 10, 12, 0),
    nivelRecordatorio: nivel,
    completada: completada,
  );
}

void main() {
  group('momentos de aviso por nivel', () {
    test('suave: 3 días y 1 día antes', () {
      expect(momentosDeAviso(entrega(NivelRecordatorio.suave)), [
        DateTime(2026, 12, 7, 12, 0),
        DateTime(2026, 12, 9, 12, 0),
      ]);
    });

    test('normal: 7, 3 y 1 día y 3 horas antes', () {
      expect(momentosDeAviso(entrega(NivelRecordatorio.normal)), [
        DateTime(2026, 12, 3, 12, 0),
        DateTime(2026, 12, 7, 12, 0),
        DateTime(2026, 12, 9, 12, 0),
        DateTime(2026, 12, 10, 9, 0),
      ]);
    });

    test(
      'intensivo: un aviso diario y avisos cada pocas horas el último día',
      () {
        final momentos = momentosDeAviso(
          entrega(
            NivelRecordatorio.intensivo,
            limite: DateTime(2026, 12, 10, 15),
          ),
        );
        // Siete avisos diarios a las 8:00 (3 al 9 de diciembre)...
        for (var d = 3; d <= 9; d++) {
          expect(momentos, contains(DateTime(2026, 12, d, 8, 0)));
        }
        // ...y los del último día, cada 3 horas.
        expect(momentos, contains(DateTime(2026, 12, 9, 15, 0)));
        expect(momentos, contains(DateTime(2026, 12, 10, 9, 0)));
        expect(momentos, contains(DateTime(2026, 12, 10, 12, 0)));
        expect(momentos.length, 12);
      },
    );

    test('intensivo no avisa en horas de descanso', () {
      final momentos = momentosDeAviso(
        entrega(
          NivelRecordatorio.intensivo,
          limite: DateTime(2026, 12, 10, 15),
        ),
      );
      expect(momentos.where(enHorasDeDescanso), isEmpty);
      // 3:00 y 6:00 del último día caen en descanso y no aparecen.
      expect(momentos, isNot(contains(DateTime(2026, 12, 10, 3, 0))));
      expect(momentos, isNot(contains(DateTime(2026, 12, 10, 6, 0))));
    });

    test('los momentos salen ordenados', () {
      for (final nivel in NivelRecordatorio.values) {
        final m = momentosDeAviso(entrega(nivel));
        final ordenados = [...m]..sort();
        expect(m, ordenados);
      }
    });
  });

  group('horas de descanso', () {
    test('22:00 a 6:59 son descanso; 7:00 y 21:59 no', () {
      expect(enHorasDeDescanso(DateTime(2026, 12, 1, 22, 0)), isTrue);
      expect(enHorasDeDescanso(DateTime(2026, 12, 1, 6, 59)), isTrue);
      expect(enHorasDeDescanso(DateTime(2026, 12, 1, 7, 0)), isFalse);
      expect(enHorasDeDescanso(DateTime(2026, 12, 1, 21, 59)), isFalse);
    });
  });

  group('aviso vigente', () {
    final normal = entrega(NivelRecordatorio.normal);

    test('antes del primer momento no hay aviso', () {
      expect(avisoVigente(normal, DateTime(2026, 12, 1)), isNull);
    });

    test('devuelve el último momento que ya pasó', () {
      expect(
        avisoVigente(normal, DateTime(2026, 12, 8)),
        DateTime(2026, 12, 7, 12, 0),
      );
      expect(
        avisoVigente(normal, DateTime(2026, 12, 10, 10)),
        DateTime(2026, 12, 10, 9, 0),
      );
    });

    test('una entrega completada no avisa', () {
      final hecha = entrega(NivelRecordatorio.normal, completada: true);
      expect(avisoVigente(hecha, DateTime(2026, 12, 9)), isNull);
    });

    test('una entrega vencida no avisa', () {
      expect(avisoVigente(normal, DateTime(2026, 12, 10, 12, 0)), isNull);
      expect(avisoVigente(normal, DateTime(2026, 12, 11)), isNull);
    });

    test('entregasConAviso ordena por la fecha límite más cercana', () {
      final a = Entrega(
        id: 'a',
        materiaId: 'm',
        titulo: 'A',
        fechaLimite: DateTime(2026, 12, 12, 12),
      );
      final b = Entrega(
        id: 'b',
        materiaId: 'm',
        titulo: 'B',
        fechaLimite: DateTime(2026, 12, 10, 12),
      );
      final lejana = Entrega(
        id: 'c',
        materiaId: 'm',
        titulo: 'C',
        fechaLimite: DateTime(2027, 2, 1),
      );
      final lista = entregasConAviso([a, lejana, b], DateTime(2026, 12, 9));
      expect(lista.map((e) => e.id), ['b', 'a']);
    });
  });

  test('textoDeAviso usa minutos, horas o días', () {
    final e = entrega(NivelRecordatorio.normal);
    expect(textoDeAviso(e, DateTime(2026, 12, 10, 11, 30)), 'Vence en 30 min');
    expect(textoDeAviso(e, DateTime(2026, 12, 10, 11, 0)), 'Vence en 1 hora');
    expect(textoDeAviso(e, DateTime(2026, 12, 10, 9, 0)), 'Vence en 3 horas');
    expect(textoDeAviso(e, DateTime(2026, 12, 9, 12, 0)), 'Vence en 1 día');
    expect(textoDeAviso(e, DateTime(2026, 12, 7, 12, 0)), 'Vence en 3 días');
  });
}
