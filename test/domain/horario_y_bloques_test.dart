import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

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
  late Entrega entrega;

  // Hoy: domingo 6 de diciembre de 2026, 3:00 p. m. El lunes 7 hay clase de
  // 8:00 a 10:00.
  setUp(() async {
    reloj = RelojFijo(DateTime(2026, 12, 6, 15, 0));
    servicio = ServicioEntregas(RepositorioEnMemoria(), reloj);
    materiaId = (await servicio.registrarMateria('Desarrollo II')).id;
    await servicio.registrarHorario(
      materiaId: materiaId,
      diaSemana: DateTime.monday,
      inicioMin: 8 * 60,
      finMin: 10 * 60,
    );
    entrega = await servicio.registrarEntrega(
      materiaId: materiaId,
      titulo: 'Proyecto',
      fechaLimite: DateTime(2026, 12, 10, 12, 0),
      horasEstimadas: 4,
    );
  });

  group('horario de clases', () {
    test('rechaza una clase que termina antes de empezar', () async {
      await expectLater(
        servicio.registrarHorario(
          materiaId: materiaId,
          diaSemana: DateTime.tuesday,
          inicioMin: 10 * 60,
          finMin: 9 * 60,
        ),
        rechazoCon('posterior a la hora de inicio'),
      );
    });

    test('rechaza una clase que se cruza con otra', () async {
      await expectLater(
        servicio.registrarHorario(
          materiaId: materiaId,
          diaSemana: DateTime.monday,
          inicioMin: 9 * 60,
          finMin: 11 * 60,
        ),
        rechazoCon('8:00 a 10:00'),
      );
    });

    test('acepta una clase que empieza cuando termina otra', () async {
      await servicio.registrarHorario(
        materiaId: materiaId,
        diaSemana: DateTime.monday,
        inicioMin: 10 * 60,
        finMin: 12 * 60,
      );
      expect((await servicio.listarHorarios()).length, 2);
    });

    test('eliminarMateria con clases las borra con ella', () async {
      await servicio.eliminarEntrega(entrega.id);
      await servicio.eliminarMateria(materiaId);
      expect(await servicio.listarHorarios(), isEmpty);
    });
  });

  group('R6: un bloque no se cruza con clases ni con otros bloques', () {
    test('rechaza 9:00 a 11:00 con el mensaje del correo', () async {
      await expectLater(
        servicio.registrarBloque(
          entregaIds: [entrega.id],
          inicio: DateTime(2026, 12, 7, 9),
          fin: DateTime(2026, 12, 7, 11),
        ),
        throwsA(
          isA<ReglaDeNegocioException>().having(
            (e) => e.mensaje,
            'mensaje',
            'Este bloque se cruza con tu clase de 8:00 a 10:00',
          ),
        ),
      );
    });

    test('acepta 10:00 a 11:00 (empieza cuando termina la clase)', () async {
      final b = await servicio.registrarBloque(
        entregaIds: [entrega.id],
        inicio: DateTime(2026, 12, 7, 10),
        fin: DateTime(2026, 12, 7, 11),
      );
      expect(b.duracion, const Duration(hours: 1));
    });

    test(
      'rechaza un bloque que se cruza con otro y acepta uno pegado',
      () async {
        await servicio.registrarBloque(
          entregaIds: [entrega.id],
          inicio: DateTime(2026, 12, 7, 10),
          fin: DateTime(2026, 12, 7, 11),
        );
        await expectLater(
          servicio.registrarBloque(
            entregaIds: [entrega.id],
            inicio: DateTime(2026, 12, 7, 10, 30),
            fin: DateTime(2026, 12, 7, 11, 30),
          ),
          rechazoCon('otro bloque de estudio de 10:00 a 11:00'),
        );
        await servicio.registrarBloque(
          entregaIds: [entrega.id],
          inicio: DateTime(2026, 12, 7, 11),
          fin: DateTime(2026, 12, 7, 12),
        );
        expect((await servicio.listarBloques()).length, 2);
      },
    );

    test('rechaza un bloque que termina después de la fecha límite', () async {
      await expectLater(
        servicio.registrarBloque(
          entregaIds: [entrega.id],
          inicio: DateTime(2026, 12, 10, 11),
          fin: DateTime(2026, 12, 10, 13),
        ),
        rechazoCon('antes de la fecha límite'),
      );
    });

    test(
      'rechaza un bloque en el pasado y uno con fin antes del inicio',
      () async {
        await expectLater(
          servicio.registrarBloque(
            entregaIds: [entrega.id],
            inicio: DateTime(2026, 12, 6, 10),
            fin: DateTime(2026, 12, 6, 11),
          ),
          rechazoCon('ya pasó'),
        );
        await expectLater(
          servicio.registrarBloque(
            entregaIds: [entrega.id],
            inicio: DateTime(2026, 12, 7, 11),
            fin: DateTime(2026, 12, 7, 10),
          ),
          rechazoCon('terminar después'),
        );
      },
    );

    test('no se agregan bloques a una entrega completada', () async {
      await servicio.completarEntrega(entrega.id);
      await expectLater(
        servicio.registrarBloque(
          entregaIds: [entrega.id],
          inicio: DateTime(2026, 12, 7, 10),
          fin: DateTime(2026, 12, 7, 11),
        ),
        rechazoCon('completada'),
      );
    });

    test('al eliminar la entrega se borran sus bloques', () async {
      await servicio.registrarBloque(
        entregaIds: [entrega.id],
        inicio: DateTime(2026, 12, 7, 10),
        fin: DateTime(2026, 12, 7, 11),
      );
      await servicio.eliminarEntrega(entrega.id);
      expect(await servicio.listarBloques(), isEmpty);
    });
  });

  group('bloques sugeridos', () {
    test(
      'se guardan y cubren las horas estimadas sin cruzarse con la clase',
      () async {
        final guardados = await servicio.generarBloques(entrega.id);
        expect(guardados, greaterThan(0));
        final bloques = await servicio.listarBloques();
        final total = bloques.fold(Duration.zero, (s, b) => s + b.duracion);
        expect(total, const Duration(hours: 4));
        // Volver a generar no agrega nada: ya están cubiertas.
        expect(await servicio.generarBloques(entrega.id), 0);
      },
    );

    test(
      'con varias entregas, la fecha límite más cercana se agenda primero',
      () async {
        final lejana = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Lectura',
          fechaLimite: DateTime(2026, 12, 20, 12),
          horasEstimadas: 2,
        );
        await servicio.generarBloquesDeTodas();
        final bloques = await servicio.listarBloques();
        final primeros = bloques
            .where((b) => b.entregaIds.contains(entrega.id))
            .map((b) => b.inicio);
        final ultimos = bloques
            .where((b) => b.entregaIds.contains(lejana.id))
            .map((b) => b.inicio);
        expect(
          primeros
              .reduce((a, b) => a.isBefore(b) ? a : b)
              .isBefore(ultimos.reduce((a, b) => a.isBefore(b) ? a : b)),
          isTrue,
        );
        // Ningún par de bloques se cruza.
        for (var i = 0; i < bloques.length; i++) {
          for (var j = i + 1; j < bloques.length; j++) {
            expect(
              bloques[i].inicio.isBefore(bloques[j].fin) &&
                  bloques[j].inicio.isBefore(bloques[i].fin),
              isFalse,
            );
          }
        }
      },
    );
  });

  group('horas estimadas y nivel de recordatorio', () {
    test('se guardan al registrar y se pueden editar', () async {
      expect(entrega.horasEstimadas, 4);
      expect(entrega.nivelRecordatorio, NivelRecordatorio.normal);
      final editada = await servicio.editarEntrega(
        entrega.id,
        horasEstimadas: 6,
        cambiarHorasEstimadas: true,
        nivelRecordatorio: NivelRecordatorio.intensivo,
      );
      expect(editada.horasEstimadas, 6);
      expect(editada.nivelRecordatorio, NivelRecordatorio.intensivo);
    });

    test('se pueden quitar las horas estimadas', () async {
      final editada = await servicio.editarEntrega(
        entrega.id,
        cambiarHorasEstimadas: true,
      );
      expect(editada.horasEstimadas, isNull);
    });

    test('rechaza horas fuera de rango', () async {
      for (final horas in [0, 81]) {
        await expectLater(
          servicio.registrarEntrega(
            materiaId: materiaId,
            titulo: 'Otra $horas',
            fechaLimite: DateTime(2026, 12, 12),
            horasEstimadas: horas,
          ),
          rechazoCon('horas estimadas'),
        );
      }
    });
  });

  group('bloques compartidos', () {
    late Entrega otra;

    setUp(() async {
      otra = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller',
        fechaLimite: DateTime(2026, 12, 9, 18, 0),
        horasEstimadas: 2,
      );
    });

    test('un bloque puede servir a varias entregas', () async {
      final bloque = await servicio.registrarBloque(
        entregaIds: [entrega.id, otra.id],
        inicio: DateTime(2026, 12, 7, 14),
        fin: DateTime(2026, 12, 7, 16),
      );
      expect(bloque.entregaIds, [entrega.id, otra.id]);
      expect(bloque.duracionPorEntrega, const Duration(hours: 1));
    });

    test('exige al menos una entrega', () async {
      await expectLater(
        servicio.registrarBloque(
          entregaIds: [],
          inicio: DateTime(2026, 12, 7, 14),
          fin: DateTime(2026, 12, 7, 15),
        ),
        rechazoCon('al menos una entrega'),
      );
    });

    test('debe terminar antes de la fecha límite más cercana', () async {
      await expectLater(
        servicio.registrarBloque(
          entregaIds: [entrega.id, otra.id],
          inicio: DateTime(2026, 12, 9, 17),
          fin: DateTime(2026, 12, 9, 19),
        ),
        rechazoCon('más cercana'),
      );
    });

    test('editar un bloque aplica R6 sin contarse a sí mismo', () async {
      final bloque = await servicio.registrarBloque(
        entregaIds: [entrega.id],
        inicio: DateTime(2026, 12, 7, 14),
        fin: DateTime(2026, 12, 7, 15),
      );
      final editado = await servicio.editarBloque(
        bloque.id,
        entregaIds: [entrega.id, otra.id],
        fin: DateTime(2026, 12, 7, 16),
      );
      expect(editado.entregaIds, [entrega.id, otra.id]);
      expect(editado.fin, DateTime(2026, 12, 7, 16));
      await expectLater(
        servicio.editarBloque(
          bloque.id,
          inicio: DateTime(2026, 12, 7, 9),
          fin: DateTime(2026, 12, 7, 10),
        ),
        rechazoCon('8:00 a 10:00'),
      );
    });

    test('generar para varias reparte las horas entre todas', () async {
      final guardados = await servicio.generarBloquesDeVarias([
        entrega.id,
        otra.id,
      ]);
      expect(guardados, greaterThan(0));
      final bloques = await servicio.listarBloques();
      expect(bloques.every((b) => b.entregaIds.length == 2), isTrue);
      final total = bloques.fold(Duration.zero, (t, b) => t + b.duracion);
      expect(total, const Duration(hours: 6));
      expect(
        bloques.every((b) => !b.fin.isAfter(DateTime(2026, 12, 9, 18))),
        isTrue,
      );
    });

    test('eliminar una entrega conserva los bloques compartidos', () async {
      await servicio.registrarBloque(
        entregaIds: [entrega.id, otra.id],
        inicio: DateTime(2026, 12, 7, 14),
        fin: DateTime(2026, 12, 7, 16),
      );
      await servicio.registrarBloque(
        entregaIds: [otra.id],
        inicio: DateTime(2026, 12, 7, 17),
        fin: DateTime(2026, 12, 7, 18),
      );
      await servicio.eliminarEntrega(otra.id);
      final bloques = await servicio.listarBloques();
      expect(bloques.length, 1);
      expect(bloques.single.entregaIds, [entrega.id]);
    });
  });
}
