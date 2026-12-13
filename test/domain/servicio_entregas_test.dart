import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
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
    final materia = await servicio.registrarMateria(
      'Desarrollo de Software II',
    );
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

    test(
      'el mensaje explica que la fecha debe ser posterior a ahora',
      () async {
        await expectLater(
          servicio.registrarEntrega(
            materiaId: materiaId,
            titulo: 'Taller 1',
            fechaLimite: DateTime(2026, 12, 6, 15, 0),
          ),
          throwsA(
            isA<ReglaDeNegocioException>().having(
              (e) => e.mensaje,
              'mensaje',
              'La fecha límite ya pasó; elige una fecha futura.',
            ),
          ),
        );
      },
    );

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
        servicio.editarEntrega(entrega.id, fechaLimite: DateTime(2026, 12, 5)),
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

    test(
      'al editar permite usar un título que existe en otra materia',
      () async {
        final otra = await servicio.registrarMateria('Cálculo');
        await servicio.registrarEntrega(
          materiaId: otra.id,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 2',
          fechaLimite: DateTime(2026, 12, 9),
        );

        final editada = await servicio.editarEntrega(
          entrega.id,
          titulo: 'Taller 1',
        );

        expect(editada.titulo, 'Taller 1');
        expect(editada.materiaId, materiaId);
      },
    );

    test(
      'permite el mismo título en varias materias y conserva todas',
      () async {
        final calculo = await servicio.registrarMateria('Cálculo');
        final fisica = await servicio.registrarMateria('Física');
        for (final id in [materiaId, calculo.id, fisica.id]) {
          await servicio.registrarEntrega(
            materiaId: id,
            titulo: 'Taller 1',
            fechaLimite: DateTime(2026, 12, 8),
          );
        }

        final pendientes = await servicio.pendientes();

        expect(pendientes, hasLength(3));
        expect(pendientes.map((e) => e.materiaId).toSet(), {
          materiaId,
          calculo.id,
          fisica.id,
        });
      },
    );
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

    test(
      'rechaza editar solo la fecha límite de una entrega completada',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        await servicio.completarEntrega(entrega.id);
        await expectLater(
          servicio.editarEntrega(
            entrega.id,
            fechaLimite: DateTime(2026, 12, 20),
          ),
          rechazoCon('ya fue completada'),
        );
      },
    );

    test(
      'rechaza editar título y fecha a la vez en una entrega completada',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        await servicio.completarEntrega(entrega.id);
        await expectLater(
          servicio.editarEntrega(
            entrega.id,
            titulo: 'Otro título',
            fechaLimite: DateTime(2026, 12, 20),
          ),
          rechazoCon('ya fue completada'),
        );
      },
    );

    test(
      'R3 se evalúa antes que R1: completada con fecha pasada dice R3',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        await servicio.completarEntrega(entrega.id);
        await expectLater(
          servicio.editarEntrega(
            entrega.id,
            fechaLimite: DateTime(2026, 12, 1),
          ),
          rechazoCon('ya fue completada'),
        );
      },
    );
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

    test('rechaza editar una entrega dejando el título vacío', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      await expectLater(
        servicio.editarEntrega(entrega.id, titulo: '   '),
        rechazoCon('título'),
      );
    });
  });

  group('Consulta de pendientes', () {
    test(
      'devuelve solo las pendientes, de la más cercana a la más lejana',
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
      },
    );

    test('con la misma fecha límite las ordena por título', () async {
      final fecha = DateTime(2026, 12, 9, 10, 0);
      final b = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'B Proyecto',
        fechaLimite: fecha,
      );
      final a = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'A Taller',
        fechaLimite: fecha,
      );

      final pendientes = await servicio.pendientes();

      expect(pendientes.map((e) => e.id), [a.id, b.id]);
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

    test('interpreta el día en hora local aunque la fecha llegue en UTC', () async {
      // 6 dic 9:00 p. m. en hora local, expresado en UTC (como lo devolvería
      // una base de datos). Debe seguir siendo "hoy" en cualquier zona horaria.
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Entrega en UTC',
        fechaLimite: DateTime(2026, 12, 6, 21, 0).toUtc(),
      );

      expect(servicio.etiquetaPlazo(entrega), 'Vence hoy');
    });
  });

  group('R4: solo se eliminan entregas pendientes', () {
    test(
      'elimina una entrega pendiente y desaparece de los pendientes',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        final otra = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 2',
          fechaLimite: DateTime(2026, 12, 9),
        );

        await servicio.eliminarEntrega(entrega.id);

        final pendientes = await servicio.pendientes();
        expect(pendientes.map((e) => e.id), [otra.id]);
      },
    );

    test('rechaza eliminar una entrega completada', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      await servicio.completarEntrega(entrega.id);

      await expectLater(
        servicio.eliminarEntrega(entrega.id),
        rechazoCon('No se puede eliminar una entrega que ya fue completada'),
      );
    });

    test(
      'una entrega completada se conserva tras el intento de borrarla',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        await servicio.completarEntrega(entrega.id);
        await servicio
            .eliminarEntrega(entrega.id)
            .then((_) {}, onError: (_) {});

        // Sigue existiendo: no se puede completar de nuevo (R3), lo que prueba
        // que no se borró.
        await expectLater(
          servicio.completarEntrega(entrega.id),
          rechazoCon('ya fue marcada como completada'),
        );
      },
    );

    test('rechaza eliminar una entrega que no existe', () async {
      await expectLater(
        servicio.eliminarEntrega('no-existe'),
        rechazoCon('no existe'),
      );
    });

    test(
      'eliminar dos veces: la segunda se rechaza porque ya no existe',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        await servicio.eliminarEntrega(entrega.id);

        await expectLater(
          servicio.eliminarEntrega(entrega.id),
          rechazoCon('no existe'),
        );
      },
    );

    test(
      'al eliminar una entrega se puede volver a usar su título (R2)',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8),
        );
        await servicio.eliminarEntrega(entrega.id);

        final nueva = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 9),
        );
        expect(nueva.titulo, 'Taller 1');
      },
    );

    test('se puede eliminar una entrega pendiente que ya venció', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
      );
      reloj.avanzarA(DateTime(2026, 12, 9, 8, 0));

      await servicio.eliminarEntrega(entrega.id);

      expect(await servicio.pendientes(), isEmpty);
    });
  });

  group('Gestionar materias', () {
    test('renombra una materia', () async {
      final renombrada = await servicio.renombrarMateria(
        materiaId,
        'Ingeniería de Software',
      );

      expect(renombrada.nombre, 'Ingeniería de Software');
      final materias = await servicio.listarMaterias();
      expect(materias.map((m) => m.nombre), ['Ingeniería de Software']);
    });

    test('renombrar quita los espacios sobrantes', () async {
      final renombrada = await servicio.renombrarMateria(
        materiaId,
        '  Cálculo  ',
      );
      expect(renombrada.nombre, 'Cálculo');
    });

    test('rechaza un nombre vacío', () async {
      await expectLater(
        servicio.renombrarMateria(materiaId, '   '),
        rechazoCon('no puede estar vacío'),
      );
    });

    test(
      'rechaza el nombre de otra materia, sin distinguir mayúsculas',
      () async {
        await servicio.registrarMateria('Física');

        await expectLater(
          servicio.renombrarMateria(materiaId, '  FÍSICA '),
          rechazoCon('Ya existe una materia'),
        );
      },
    );

    test('permite cambiar solo las mayúsculas del propio nombre', () async {
      final renombrada = await servicio.renombrarMateria(
        materiaId,
        'DESARROLLO DE SOFTWARE II',
      );
      expect(renombrada.nombre, 'DESARROLLO DE SOFTWARE II');
    });

    test('renombrar una materia que no existe se rechaza', () async {
      await expectLater(
        servicio.renombrarMateria('no-existe', 'Otra'),
        rechazoCon('no existe'),
      );
    });

    test('R5: no elimina una materia con entregas pendientes', () async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8, 10, 0),
      );

      await expectLater(
        servicio.eliminarMateria(materiaId),
        rechazoCon('tiene 1 entrega pendiente'),
      );
      expect(await servicio.listarMaterias(), hasLength(1));
    });

    test('R5: el mensaje cuenta varias pendientes', () async {
      for (final titulo in ['Taller 1', 'Taller 2']) {
        await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: titulo,
          fechaLimite: DateTime(2026, 12, 8, 10, 0),
        );
      }

      await expectLater(
        servicio.eliminarMateria(materiaId),
        rechazoCon('tiene 2 entregas pendientes'),
      );
    });

    test(
      'borde: con una sola pendiente entre varias completadas, se rechaza',
      () async {
        final completada = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Hecha',
          fechaLimite: DateTime(2026, 12, 8, 10, 0),
        );
        await servicio.completarEntrega(completada.id);
        await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Pendiente',
          fechaLimite: DateTime(2026, 12, 9, 10, 0),
        );

        await expectLater(
          servicio.eliminarMateria(materiaId),
          rechazoCon('tiene 1 entrega pendiente'),
        );
      },
    );

    test('elimina una materia sin entregas', () async {
      await servicio.eliminarMateria(materiaId);
      expect(await servicio.listarMaterias(), isEmpty);
    });

    test('elimina una materia que solo tiene completadas, con ellas', () async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Hecha',
        fechaLimite: DateTime(2026, 12, 8, 10, 0),
      );
      await servicio.completarEntrega(entrega.id);

      await servicio.eliminarMateria(materiaId);

      expect(await servicio.listarMaterias(), isEmpty);
      expect(await servicio.completadasRecientes(), isEmpty);
    });

    test(
      'al eliminar una pendiente, la materia ya se puede eliminar',
      () async {
        final entrega = await servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 1',
          fechaLimite: DateTime(2026, 12, 8, 10, 0),
        );
        await servicio.eliminarEntrega(entrega.id);

        await servicio.eliminarMateria(materiaId);
        expect(await servicio.listarMaterias(), isEmpty);
      },
    );

    test('eliminar una materia que no existe se rechaza', () async {
      await expectLater(
        servicio.eliminarMateria('no-existe'),
        rechazoCon('no existe'),
      );
    });

    test('el nombre liberado se puede usar en otra materia', () async {
      await servicio.eliminarMateria(materiaId);
      final nueva = await servicio.registrarMateria(
        'Desarrollo de Software II',
      );
      expect(nueva.nombre, 'Desarrollo de Software II');
    });
  });

  group('Completadas de los últimos 7 días', () {
    // Se consulta siempre el 13 de diciembre, 3:00 p. m.: el límite queda
    // en el 6 de diciembre, 3:00 p. m.
    final consulta = DateTime(2026, 12, 13, 15, 0);

    Future<Entrega> completarEn(String titulo, DateTime momento) async {
      reloj.avanzarA(DateTime(2026, 12, 1));
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: titulo,
        fechaLimite: DateTime(2026, 12, 30),
      );
      reloj.avanzarA(momento);
      return servicio.completarEntrega(entrega.id);
    }

    test('incluye lo completado hace 6 días y excluye lo de hace 8', () async {
      final reciente = await completarEn('Reciente', DateTime(2026, 12, 7, 10));
      await completarEn('Antigua', DateTime(2026, 12, 5, 10));

      reloj.avanzarA(consulta);
      final lista = await servicio.completadasRecientes();

      expect(lista.map((e) => e.id), [reciente.id]);
    });

    test('borde: exactamente 7 días se incluye; un minuto antes, no', () async {
      final justo = await completarEn('Justo', DateTime(2026, 12, 6, 15, 0));
      await completarEn('Un minuto antes', DateTime(2026, 12, 6, 14, 59));

      reloj.avanzarA(consulta);
      final lista = await servicio.completadasRecientes();

      expect(lista.map((e) => e.id), [justo.id]);
    });

    test('van de la más reciente a la más antigua', () async {
      final primera = await completarEn('Primera', DateTime(2026, 12, 8, 9));
      final segunda = await completarEn('Segunda', DateTime(2026, 12, 10, 9));
      final tercera = await completarEn('Tercera', DateTime(2026, 12, 9, 9));

      reloj.avanzarA(consulta);
      final lista = await servicio.completadasRecientes();

      expect(lista.map((e) => e.id), [segunda.id, tercera.id, primera.id]);
    });

    test('no incluye las pendientes', () async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Pendiente',
        fechaLimite: DateTime(2026, 12, 30),
      );

      reloj.avanzarA(consulta);
      expect(await servicio.completadasRecientes(), isEmpty);
    });

    test('con el paso del tiempo una completada sale de la lista', () async {
      final entrega = await completarEn('Taller', DateTime(2026, 12, 7, 10));

      reloj.avanzarA(DateTime(2026, 12, 14, 10, 0));
      expect((await servicio.completadasRecientes()).map((e) => e.id), [
        entrega.id,
      ]);

      reloj.avanzarA(DateTime(2026, 12, 14, 10, 1));
      expect(await servicio.completadasRecientes(), isEmpty);
    });
  });

  group('Descripción, importancia y fecha de completado', () {
    Future<Entrega> crear({String? descripcion, Importancia? importancia}) {
      return servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 8),
        descripcion: descripcion,
        importancia: importancia ?? Importancia.media,
      );
    }

    test(
      'por defecto no tiene descripción y su importancia es media',
      () async {
        final entrega = await crear();
        expect(entrega.descripcion, isNull);
        expect(entrega.importancia, Importancia.media);
        expect(entrega.completadaEn, isNull);
      },
    );

    test(
      'guarda la importancia elegida y la descripción sin espacios sobrantes',
      () async {
        final entrega = await crear(
          descripcion: '  Leer el capítulo 3  ',
          importancia: Importancia.alta,
        );
        expect(entrega.descripcion, 'Leer el capítulo 3');
        expect(entrega.importancia, Importancia.alta);
      },
    );

    test('una descripción en blanco se guarda como si no hubiera', () async {
      final entrega = await crear(descripcion: '   ');
      expect(entrega.descripcion, isNull);
    });

    test('acepta 500 caracteres y rechaza 501', () async {
      final limite = 'a' * Entrega.maxDescripcion;
      final entrega = await crear(descripcion: limite);
      expect(entrega.descripcion, limite);

      await expectLater(
        servicio.registrarEntrega(
          materiaId: materiaId,
          titulo: 'Taller 2',
          fechaLimite: DateTime(2026, 12, 8),
          descripcion: '${limite}a',
        ),
        rechazoCon('descripción'),
      );
    });

    test('editar cambia la importancia y la descripción', () async {
      final entrega = await crear(descripcion: 'Texto inicial');
      final editada = await servicio.editarEntrega(
        entrega.id,
        descripcion: 'Texto nuevo',
        importancia: Importancia.baja,
      );
      expect(editada.descripcion, 'Texto nuevo');
      expect(editada.importancia, Importancia.baja);
    });

    test('editar solo el título conserva descripción e importancia', () async {
      final entrega = await crear(
        descripcion: 'Texto inicial',
        importancia: Importancia.alta,
      );
      final editada = await servicio.editarEntrega(
        entrega.id,
        titulo: 'Taller 1 bis',
      );
      expect(editada.descripcion, 'Texto inicial');
      expect(editada.importancia, Importancia.alta);
    });

    test('editar con la descripción en blanco la borra', () async {
      final entrega = await crear(descripcion: 'Texto inicial');
      final editada = await servicio.editarEntrega(
        entrega.id,
        descripcion: '   ',
      );
      expect(editada.descripcion, isNull);
    });

    test('editar con una descripción demasiado larga se rechaza', () async {
      final entrega = await crear();
      await expectLater(
        servicio.editarEntrega(
          entrega.id,
          descripcion: 'a' * (Entrega.maxDescripcion + 1),
        ),
        rechazoCon('descripción'),
      );
    });

    test('completar guarda el momento exacto en que se completó', () async {
      final entrega = await crear();
      reloj.avanzarA(DateTime(2026, 12, 7, 9, 30));
      final completada = await servicio.completarEntrega(entrega.id);
      expect(completada.completadaEn, DateTime(2026, 12, 7, 9, 30));
    });

    test('completar conserva la descripción y la importancia', () async {
      final entrega = await crear(
        descripcion: 'Texto inicial',
        importancia: Importancia.alta,
      );
      final completada = await servicio.completarEntrega(entrega.id);
      expect(completada.descripcion, 'Texto inicial');
      expect(completada.importancia, Importancia.alta);
    });
  });

  group('Importancia', () {
    test(
      'se convierte desde el texto guardado y usa media si no lo entiende',
      () {
        expect(Importancia.desde('baja'), Importancia.baja);
        expect(Importancia.desde('media'), Importancia.media);
        expect(Importancia.desde('alta'), Importancia.alta);
        expect(Importancia.desde('urgente'), Importancia.media);
        expect(Importancia.desde(null), Importancia.media);
      },
    );
  });
}
