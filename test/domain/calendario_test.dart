import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/domain/calendario.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';

Entrega _entrega(String id, DateTime fecha, {String titulo = 'Taller'}) {
  return Entrega(id: id, materiaId: 'm1', titulo: titulo, fechaLimite: fecha);
}

void main() {
  group('Cuadrícula del mes', () {
    test('diciembre de 2026: del lunes 30 de nov. al domingo 3 de ene.', () {
      final dias = diasDeLaCuadricula(DateTime(2026, 12));

      expect(dias.first, DateTime(2026, 11, 30));
      expect(dias.last, DateTime(2027, 1, 3));
      expect(dias.length, 35);
    });

    test(
      'febrero de 2027 empieza en lunes y termina en domingo: 4 semanas',
      () {
        final dias = diasDeLaCuadricula(DateTime(2027, 2));

        expect(dias.first, DateTime(2027, 2, 1));
        expect(dias.last, DateTime(2027, 2, 28));
        expect(dias.length, 28);
      },
    );

    test('agosto de 2027 empieza en domingo: necesita 6 semanas', () {
      final dias = diasDeLaCuadricula(DateTime(2027, 8));

      expect(dias.first, DateTime(2027, 7, 26));
      expect(dias.last, DateTime(2027, 9, 5));
      expect(dias.length, 42);
    });

    test('febrero de un año bisiesto incluye el 29', () {
      final dias = diasDeLaCuadricula(DateTime(2028, 2));

      expect(dias, contains(DateTime(2028, 2, 29)));
      expect(dias.first, DateTime(2028, 1, 31));
      expect(dias.last, DateTime(2028, 3, 5));
    });

    test('en cualquier mes de 2026 a 2028 la cuadrícula es correcta', () {
      for (var anio = 2026; anio <= 2028; anio++) {
        for (var mes = 1; mes <= 12; mes++) {
          final dias = diasDeLaCuadricula(DateTime(anio, mes));
          expect(dias.first.weekday, DateTime.monday, reason: '$anio-$mes');
          expect(dias.last.weekday, DateTime.sunday, reason: '$anio-$mes');
          expect(dias.length % 7, 0, reason: '$anio-$mes');
          // Días seguidos, sin saltos ni repetidos.
          for (var i = 1; i < dias.length; i++) {
            expect(
              dias[i],
              DateTime(
                dias[i - 1].year,
                dias[i - 1].month,
                dias[i - 1].day + 1,
              ),
              reason: '$anio-$mes',
            );
          }
          // Están todos los días del mes.
          final delMes = DateTime(anio, mes + 1, 0).day;
          for (var d = 1; d <= delMes; d++) {
            expect(
              dias,
              contains(DateTime(anio, mes, d)),
              reason: '$anio-$mes',
            );
          }
        }
      }
    });
  });

  group('Meses y textos', () {
    test('sumarMeses cruza el cambio de año hacia adelante y hacia atrás', () {
      expect(sumarMeses(DateTime(2026, 12, 15), 1), DateTime(2027, 1));
      expect(sumarMeses(DateTime(2027, 1, 31), -1), DateTime(2026, 12));
      expect(sumarMeses(DateTime(2026, 5, 20), 0), DateTime(2026, 5));
    });

    test('sumarMeses desde el día 31 no se salta ningún mes', () {
      expect(sumarMeses(DateTime(2026, 1, 31), 1), DateTime(2026, 2));
      expect(sumarMeses(DateTime(2026, 3, 31), -1), DateTime(2026, 2));
    });

    test('título del mes y descripción del día', () {
      expect(tituloDelMes(DateTime(2026, 12)), 'Diciembre 2026');
      expect(
        descripcionDelDia(DateTime(2026, 12, 8)),
        'martes, 8 de diciembre',
      );
      expect(
        descripcionDelDia(DateTime(2026, 12, 6)),
        'domingo, 6 de diciembre',
      );
    });

    test('mismoDia ignora la hora', () {
      expect(
        mismoDia(DateTime(2026, 12, 6, 0, 1), DateTime(2026, 12, 6, 23, 59)),
        isTrue,
      );
      expect(
        mismoDia(DateTime(2026, 12, 6, 23, 59), DateTime(2026, 12, 7, 0, 0)),
        isFalse,
      );
    });
  });

  group('Agrupar entregas por día', () {
    test(
      'las junta por día de la fecha límite, ordenadas por hora y título',
      () {
        final tarde = _entrega('1', DateTime(2026, 12, 8, 23, 59), titulo: 'B');
        final temprano = _entrega(
          '2',
          DateTime(2026, 12, 8, 8, 0),
          titulo: 'C',
        );
        final igualHoraA = _entrega(
          '3',
          DateTime(2026, 12, 9, 10, 0),
          titulo: 'a',
        );
        final igualHoraB = _entrega(
          '4',
          DateTime(2026, 12, 9, 10, 0),
          titulo: 'B',
        );

        final grupos = agruparPorDia([tarde, igualHoraB, temprano, igualHoraA]);

        expect(grupos.keys.length, 2);
        expect(grupos[DateTime(2026, 12, 8)]!.map((e) => e.id), ['2', '1']);
        expect(grupos[DateTime(2026, 12, 9)]!.map((e) => e.id), ['3', '4']);
      },
    );

    test('23:59 y 00:00 caen en días distintos', () {
      final a = _entrega('1', DateTime(2026, 12, 8, 23, 59));
      final b = _entrega('2', DateTime(2026, 12, 9, 0, 0));

      final grupos = agruparPorDia([a, b]);

      expect(grupos[DateTime(2026, 12, 8)]!.single.id, '1');
      expect(grupos[DateTime(2026, 12, 9)]!.single.id, '2');
    });

    test('sin entregas devuelve un mapa vacío', () {
      expect(agruparPorDia(const []), isEmpty);
    });
  });
}
