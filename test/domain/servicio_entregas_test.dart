import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

/// Espera que la acción sea rechazada con un mensaje que contenga [fragmento].
Matcher rechazoCon(String fragmento) => throwsA(
      isA<ReglaDeNegocioException>().having(
        (e) => e.mensaje,
        'mensaje',
        contains(fragmento),
      ),
    );

void main() {
  late RelojFijo reloj;
  late ServicioEntregas servicio;
  late String materiaId;

  // "Ahora" fijo: 6 de diciembre de 2026, 3:00 p. m.
  setUp(() async {
    reloj = RelojFijo(DateTime(2026, 12, 6, 15, 0));
    servicio = ServicioEntregas(RepositorioEnMemoria(), reloj);
    final materia = await servicio.registrarMateria('Desarrollo de Software II');
    materiaId = materia.id;
  });

  group('R1: la fecha límite debe ser posterior a ahora', () {
    test('acepta una fecha futura', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8, 23, 59),
      );
      expect(entrega.titulo, 'Taller 1');
      expect(entrega.completada, isFalse);
    });

    test('rechaza una fecha que ya pasó', () async {
      await expectLater(
        servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 6, 13, 0),
        ),
        rechazoCon('ya pasó'),
      );
    });

    test('borde: rechaza una fecha exactamente igual a ahora', () async {
      await expectLater(
        servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 6, 15, 0),
        ),
        rechazoCon('ya pasó'),
      );
    });

    test('borde: acepta una fecha un minuto después de ahora', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 6, 15, 1),
      );
      expect(entrega.id, isNotEmpty);
    });

    test('al editar también rechaza una fecha pasada', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      await expectLater(
        servicio.editarEntrega(
          entrega.id,
          fechaLimite: DateTime(2026, 12, 5),
        ),
        rechazoCon('ya pasó'),
      );
    });
  });

  group('R2: no se repite el título dentro de la misma materia', () {
    test('rechaza el mismo título (ignorando mayúsculas y espacios)', () async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      await expectLater(
        servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: '  taller 1 ',
          fechaLimite: DateTime(2026, 12, 9),
        ),
        rechazoCon('Ya existe una entrega'),
      );
    });

    test('acepta el mismo título en otra materia', () async {
      final otra = await servicio.registrarMateria('Cálculo');
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      final entrega = await servicio.registrarEntrega(
        materiaId: otra.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 9),
      );
      expect(entrega.materiaId, otra.id);
    });

    test('al editar rechaza cambiar al título de otra entrega', () async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      final segunda = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 2',
        fechaLimite: DateTime(2026, 12, 9),
      );
      await expectLater(
        servicio.editarEntrega(segunda.id, titulo: 'Taller 1'),
        rechazoCon('Ya existe una entrega'),
      );
    });

    test('al editar permite conservar su propio título', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      final editada = await servicio.editarEntrega(
        entrega.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 10),
      );
      expect(editada.fechaLimite, DateTime(2026, 12, 10));
    });
  });

  group('R3: una entrega completada no se completa ni se edita de nuevo', () {
    test('completar marca la entrega como completada', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      final completada = await servicio.completarEntrega(entrega.id);
      expect(completada.completada, isTrue);
    });

    test('rechaza completar dos veces la misma entrega', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      await servicio.completarEntrega(entrega.id);
      await expectLater(
        servicio.completarEntrega(entrega.id),
        rechazoCon('ya fue marcada'),
      );
    });

    test('rechaza editar una entrega completada', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      await servicio.completarEntrega(entrega.id);
      await expectLater(
        servicio.editarEntrega(entrega.id, titulo: 'Otro título'),
        rechazoCon('ya fue completada'),
      );
    });

    test('permite completar una entrega ya vencida', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      reloj.avanzarA(DateTime(2026, 12, 9, 8, 0));
      final completada = await servicio.completarEntrega(entrega.id);
      expect(completada.completada, isTrue);
    });
  });

  group('Datos incompletos o inexistentes', () {
    test('rechaza una entrega sin título', () async {
      await expectLater(
        servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: '   ',
          fechaLimite: DateTime(2026, 12, 8),
        ),
        rechazoCon('título'),
      );
    });

    test('rechaza una entrega de una materia que no existe', () async {
      await expectLater(
        servicio.registrarEntrega(
          materiaId: 'no-existe',
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        ),
        rechazoCon('materia seleccionada no existe'),
      );
    });

    test('rechaza una materia sin nombre', () async {
      await expectLater(
        servicio.registrarMateria('  '),
        rechazoCon('nombre de la materia'),
      );
    });

    test('rechaza una materia repetida', () async {
      await expectLater(
        servicio.registrarMateria('desarrollo de software ii'),
        rechazoCon('Ya existe una materia'),
      );
    });

    test('rechaza completar una entrega que no existe', () async {
      await expectLater(
        servicio.completarEntrega('no-existe'),
        rechazoCon('no existe'),
      );
    });
  });

  group('Consulta de pendientes', () {
    test('devuelve solo las pendientes, de la más cercana a la más lejana',
        () async {
      final lejana = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Lejana',
        fechaLimite: DateTime(2026, 12, 20),
      );
      final cercana = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Cercana',
        fechaLimite: DateTime(2026, 12, 7),
      );
      final hecha = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Hecha',
        fechaLimite: DateTime(2026, 12, 10),
      );
      await servicio.completarEntrega(hecha.id);

      final pendientes = await servicio.pendientes();

      expect(pendientes.map((e) => e.id), [cercana.id, lejana.id]);
    });
  });

  group('Etiqueta de plazo (depende del reloj inyectado)', () {
    test('muestra hoy, mañana, en N días y vencida', () async {
      final hoy = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Hoy',
        fechaLimite: DateTime(2026, 12, 6, 18, 0),
      );
      final manana = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Mañana',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );
      final enTresDias = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'En tres días',
        fechaLimite: DateTime(2026, 12, 9, 10, 0),
      );

      expect(servicio.etiquetaPlazo(hoy), 'Vence hoy');
      expect(servicio.etiquetaPlazo(manana), 'Vence mañana');
      expect(servicio.etiquetaPlazo(enTresDias), 'Vence en 3 días');

      reloj.avanzarA(DateTime(2026, 12, 6, 19, 0));
      expect(servicio.etiquetaPlazo(hoy), 'Vencida');
    });
  });
}
