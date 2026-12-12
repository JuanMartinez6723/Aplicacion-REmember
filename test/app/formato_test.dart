import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/formato.dart';

void main() {
  group('cambioLaFecha', () {
    final original = DateTime(2026, 12, 8, 23, 59);

    test('la misma fecha y hora no es un cambio', () {
      expect(cambioLaFecha(original, DateTime(2026, 12, 8, 23, 59)), isFalse);
    });

    test('ignora los segundos de la fecha original', () {
      expect(
        cambioLaFecha(
          DateTime(2026, 12, 8, 23, 59, 30),
          DateTime(2026, 12, 8, 23, 59),
        ),
        isFalse,
      );
    });

    test('un minuto de diferencia sí es un cambio', () {
      expect(cambioLaFecha(original, DateTime(2026, 12, 9, 0, 0)), isTrue);
      expect(cambioLaFecha(original, DateTime(2026, 12, 8, 23, 58)), isTrue);
    });

    test('sin fecha original, cualquier fecha es un cambio', () {
      expect(cambioLaFecha(null, DateTime(2026, 12, 8, 23, 59)), isTrue);
    });
  });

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
