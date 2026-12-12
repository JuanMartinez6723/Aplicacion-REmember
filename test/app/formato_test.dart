import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/formato.dart';

void main() {
  group('formatearFechaHora', () {
    test('muestra día, mes en español, año y hora de 24 horas', () {
      expect(
        formatearFechaHora(DateTime(2026, 12, 8, 23, 59)),
        '8 dic 2026, 23:59',
      );
    });

    test('completa con cero la hora y los minutos', () {
      expect(
        formatearFechaHora(DateTime(2026, 1, 5, 7, 5)),
        '5 ene 2026, 07:05',
      );
    });
  });
}
