import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/data/configuracion.dart';
import 'package:recordatorios_entregas/data/repositorio_supabase.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pruebas de integración: el servicio de reglas trabajando con el repositorio
/// real contra Supabase.
///
/// Se ejecutan solo si hay configuración:
///   flutter test --dart-define-from-file=env.json
/// Sin ella, el grupo se omite (y se indica el motivo). Cada prueba borra los
/// datos que crea.
void main() {
  group(
    'Servicio + repositorio Supabase (integración)',
    skip: ConfiguracionSupabase.estaCompleta
        ? false
        : 'Sin configuración. Ejecuta con --dart-define-from-file=env.json',
    () {
      late SupabaseClient cliente;
      late RelojFijo reloj;
      late ServicioEntregas servicio;
      final materiasCreadas = <String>[];

      setUp(() {
        cliente = SupabaseClient(
          ConfiguracionSupabase.url,
          ConfiguracionSupabase.clave,
        );
        reloj = RelojFijo(DateTime(2026, 12, 6, 15, 0));
        servicio = ServicioEntregas(RepositorioSupabase(cliente), reloj);
      });

      tearDown(() async {
        // La base solo borra una materia sin entregas pendientes (R5), así que
        // primero se borran las pendientes; las completadas se van con la
        // materia (on delete cascade).
        for (final id in materiasCreadas) {
          await cliente
              .from('entregas')
              .delete()
              .eq('materia_id', id)
              .eq('completada', false);
          await cliente.from('materias').delete().eq('id', id);
        }
        materiasCreadas.clear();
      });

      test('recorrido completo: guarda, consulta, edita y completa', () async {
        final sufijo = DateTime.now().microsecondsSinceEpoch;
        final materia = await servicio.registrarMateria(
          'Prueba integración $sufijo',
        );
        materiasCreadas.add(materia.id);

        final entrega = await servicio.registrarEntrega(
          materiaId: materia.id,
          titulo: 'Taller $sufijo',
          fechaLimite: DateTime(2026, 12, 8, 23, 59),
        );
        expect(entrega.fechaLimite, DateTime(2026, 12, 8, 23, 59));

        final pendientes = await servicio.pendientes();
        expect(pendientes.map((e) => e.id), contains(entrega.id));

        final editada = await servicio.editarEntrega(
          entrega.id,
          titulo: 'Taller editado $sufijo',
        );
        expect(editada.titulo, 'Taller editado $sufijo');

        await servicio.completarEntrega(entrega.id);
        final despues = await servicio.pendientes();
        expect(despues.map((e) => e.id), isNot(contains(entrega.id)));
      });

      test(
        'guarda horario, horas estimadas, nivel y bloques; aplica R6',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final materia = await servicio.registrarMateria(
            'Horario integración $sufijo',
          );
          materiasCreadas.add(materia.id);
          // Martes de 3:00 a 4:00 (franja que no se usa en la vida real, porque la base es compartida).
          final clase = await servicio.registrarHorario(
            materiaId: materia.id,
            diaSemana: DateTime.tuesday,
            inicioMin: 3 * 60,
            finMin: 4 * 60,
          );
          final entrega = await servicio.registrarEntrega(
            materiaId: materia.id,
            titulo: 'Proyecto $sufijo',
            fechaLimite: DateTime(2026, 12, 10, 12),
            horasEstimadas: 4,
            nivelRecordatorio: NivelRecordatorio.intensivo,
          );
          expect(entrega.horasEstimadas, 4);
          expect(entrega.nivelRecordatorio, NivelRecordatorio.intensivo);

          await expectLater(
            servicio.registrarBloque(
              entregaIds: [entrega.id],
              inicio: DateTime(2026, 12, 8, 3, 30),
              fin: DateTime(2026, 12, 8, 4, 30),
            ),
            throwsA(
              isA<ReglaDeNegocioException>().having(
                (e) => e.mensaje,
                'mensaje',
                'Este bloque se cruza con tu clase de 3:00 a 4:00',
              ),
            ),
          );
          final bloque = await servicio.registrarBloque(
            entregaIds: [entrega.id],
            inicio: DateTime(2026, 12, 8, 4),
            fin: DateTime(2026, 12, 8, 5),
          );
          expect(bloque.inicio, DateTime(2026, 12, 8, 4));

          final horarios = await servicio.listarHorarios();
          expect(horarios.map((h) => h.id), contains(clase.id));
          final bloques = await servicio.listarBloques();
          expect(bloques.map((b) => b.id), contains(bloque.id));

          await servicio.eliminarBloque(bloque.id);
          await servicio.eliminarHorario(clase.id);
        },
      );

      test(
        'los datos siguen ahí con una conexión nueva (persistencia)',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final materia = await servicio.registrarMateria(
            'Prueba persistencia $sufijo',
          );
          materiasCreadas.add(materia.id);
          final entrega = await servicio.registrarEntrega(
            materiaId: materia.id,
            titulo: 'Entrega $sufijo',
            fechaLimite: DateTime(2026, 12, 9, 10, 0),
          );

          // Un cliente nuevo equivale a cerrar y volver a abrir la aplicación.
          final otroCliente = SupabaseClient(
            ConfiguracionSupabase.url,
            ConfiguracionSupabase.clave,
          );
          final otroServicio = ServicioEntregas(
            RepositorioSupabase(otroCliente),
            reloj,
          );

          final pendientes = await otroServicio.pendientes();
          expect(pendientes.map((e) => e.id), contains(entrega.id));

          // Se conservan también los demás datos, no solo el identificador.
          final guardada = pendientes.firstWhere((e) => e.id == entrega.id);
          expect(guardada.titulo, 'Entrega $sufijo');
          expect(guardada.materiaId, materia.id);
          expect(guardada.fechaLimite, DateTime(2026, 12, 9, 10, 0));
          expect(guardada.completada, isFalse);

          // El estado "completada" también persiste con otra conexión nueva.
          await otroServicio.completarEntrega(entrega.id);
          final tercerCliente = SupabaseClient(
            ConfiguracionSupabase.url,
            ConfiguracionSupabase.clave,
          );
          final releida = await RepositorioSupabase(tercerCliente)
              .buscarEntrega(entrega.id);
          expect(releida?.completada, isTrue);
          expect(releida?.titulo, 'Entrega $sufijo');
          expect(releida?.fechaLimite, DateTime(2026, 12, 9, 10, 0));
        },
      );

      test(
        'guarda y recupera descripción, importancia y fecha de completado',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final materia = await servicio.registrarMateria(
            'Prueba modelo $sufijo',
          );
          materiasCreadas.add(materia.id);

          final sinDatos = await servicio.registrarEntrega(
            materiaId: materia.id,
            titulo: 'Sin extras $sufijo',
            fechaLimite: DateTime(2026, 12, 9, 10, 0),
          );
          expect(sinDatos.descripcion, isNull);
          expect(sinDatos.importancia, Importancia.media);
          expect(sinDatos.completadaEn, isNull);

          final entrega = await servicio.registrarEntrega(
            materiaId: materia.id,
            titulo: 'Con extras $sufijo',
            fechaLimite: DateTime(2026, 12, 9, 10, 0),
            descripcion: 'Leer el capítulo 3',
            importancia: Importancia.alta,
          );
          expect(entrega.descripcion, 'Leer el capítulo 3');
          expect(entrega.importancia, Importancia.alta);

          reloj.avanzarA(DateTime(2026, 12, 7, 9, 30));
          await servicio.completarEntrega(entrega.id);

          final otroCliente = SupabaseClient(
            ConfiguracionSupabase.url,
            ConfiguracionSupabase.clave,
          );
          final releida = await RepositorioSupabase(otroCliente)
              .buscarEntrega(entrega.id);
          expect(releida?.descripcion, 'Leer el capítulo 3');
          expect(releida?.importancia, Importancia.alta);
          expect(releida?.completadaEn, DateTime(2026, 12, 7, 9, 30));
        },
      );

      test(
        'la base de datos rechaza una descripción de más de 500 caracteres',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final repositorio = RepositorioSupabase(cliente);
          final materia = await repositorio.crearMateria(
            'Prueba límite $sufijo',
          );
          materiasCreadas.add(materia.id);

          await expectLater(
            repositorio.crearEntrega(
              materiaId: materia.id,
              titulo: 'Descripción larga',
              fechaLimite: DateTime(2026, 12, 9),
              descripcion: 'a' * (Entrega.maxDescripcion + 1),
            ),
            throwsA(isA<ServicioNoDisponibleException>()),
          );
        },
      );

      test(
        'eliminar una entrega pendiente la borra de la base de datos',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final materia = await servicio.registrarMateria(
            'Prueba eliminar $sufijo',
          );
          materiasCreadas.add(materia.id);
          final entrega = await servicio.registrarEntrega(
            materiaId: materia.id,
            titulo: 'Para eliminar $sufijo',
            fechaLimite: DateTime(2026, 12, 9, 10, 0),
          );

          await servicio.eliminarEntrega(entrega.id);

          final otroCliente = SupabaseClient(
            ConfiguracionSupabase.url,
            ConfiguracionSupabase.clave,
          );
          final releida = await RepositorioSupabase(otroCliente)
              .buscarEntrega(entrega.id);
          expect(releida, isNull);
        },
      );

      test('R4: el servicio rechaza eliminar una entrega completada', () async {
        final sufijo = DateTime.now().microsecondsSinceEpoch;
        final materia = await servicio.registrarMateria('Prueba R4 $sufijo');
        materiasCreadas.add(materia.id);
        final entrega = await servicio.registrarEntrega(
          materiaId: materia.id,
          titulo: 'Completada $sufijo',
          fechaLimite: DateTime(2026, 12, 9, 10, 0),
        );
        await servicio.completarEntrega(entrega.id);

        await expectLater(
          servicio.eliminarEntrega(entrega.id),
          throwsA(isA<ReglaDeNegocioException>()),
        );
        expect(
          await RepositorioSupabase(cliente).buscarEntrega(entrega.id),
          isNotNull,
        );
      });

      test('R4 también la protege la base de datos si se salta el servicio: '
          'una entrega completada no se borra', () async {
        final sufijo = DateTime.now().microsecondsSinceEpoch;
        final materia = await servicio.registrarMateria(
          'Prueba R4 base $sufijo',
        );
        materiasCreadas.add(materia.id);
        final entrega = await servicio.registrarEntrega(
          materiaId: materia.id,
          titulo: 'Completada $sufijo',
          fechaLimite: DateTime(2026, 12, 9, 10, 0),
        );
        await servicio.completarEntrega(entrega.id);

        // Borrado directo con la clave pública, sin pasar por el servicio.
        final borradas = await cliente
            .from('entregas')
            .delete()
            .eq('id', entrega.id)
            .select();

        expect(borradas, isEmpty);
        expect(
          await RepositorioSupabase(cliente).buscarEntrega(entrega.id),
          isNotNull,
        );
      });

      test('eliminar una entrega que ya no existe no se reporta como servicio '
          'caído', () async {
        final repositorio = RepositorioSupabase(cliente);

        await expectLater(
          repositorio.eliminarEntrega('00000000-0000-4000-8000-000000000000'),
          throwsA(
            isA<ReglaDeNegocioException>().having(
              (e) => e.mensaje,
              'mensaje',
              'La entrega indicada no existe.',
            ),
          ),
        );
      });

      test(
        'actualizar una entrega que ya no existe no se reporta como servicio '
        'caído',
        () async {
          final repositorio = RepositorioSupabase(cliente);
          final inexistente = Entrega(
            id: '00000000-0000-4000-8000-000000000000',
            materiaId: '00000000-0000-4000-8000-000000000001',
            titulo: 'Entrega fantasma',
            fechaLimite: DateTime(2026, 12, 9, 10, 0),
          );

          await expectLater(
            repositorio.actualizarEntrega(inexistente),
            throwsA(
              isA<ReglaDeNegocioException>().having(
                (e) => e.mensaje,
                'mensaje',
                'La entrega indicada no existe.',
              ),
            ),
          );
        },
      );

      test(
        'R2 también la protege la base de datos si se salta el servicio',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final repositorio = RepositorioSupabase(cliente);
          final materia = await repositorio.crearMateria(
            'Prueba duplicado $sufijo',
          );
          materiasCreadas.add(materia.id);
          await repositorio.crearEntrega(
            materiaId: materia.id,
            titulo: 'Taller 1',
            fechaLimite: DateTime(2026, 12, 8),
          );

          await expectLater(
            repositorio.crearEntrega(
              materiaId: materia.id,
              titulo: ' TALLER 1 ',
              fechaLimite: DateTime(2026, 12, 9),
            ),
            throwsA(isA<ReglaDeNegocioException>()),
          );
        },
      );

      test('renombra una materia y rechaza un nombre repetido', () async {
        final sufijo = DateTime.now().microsecondsSinceEpoch;
        final a = await servicio.registrarMateria('Prueba renombrar A $sufijo');
        final b = await servicio.registrarMateria('Prueba renombrar B $sufijo');
        materiasCreadas.addAll([a.id, b.id]);

        final renombrada = await servicio.renombrarMateria(
          a.id,
          'Prueba renombrada $sufijo',
        );
        expect(renombrada.nombre, 'Prueba renombrada $sufijo');

        await expectLater(
          servicio.renombrarMateria(b.id, ' PRUEBA RENOMBRADA $sufijo '),
          throwsA(isA<ReglaDeNegocioException>()),
        );
      });

      test(
        'R5: el servicio rechaza eliminar una materia con pendientes',
        () async {
          final sufijo = DateTime.now().microsecondsSinceEpoch;
          final materia = await servicio.registrarMateria('Prueba R5 $sufijo');
          materiasCreadas.add(materia.id);
          await servicio.registrarEntrega(
            materiaId: materia.id,
            titulo: 'Taller',
            fechaLimite: DateTime(2026, 12, 8),
          );

          await expectLater(
            servicio.eliminarMateria(materia.id),
            throwsA(isA<ReglaDeNegocioException>()),
          );
          expect(
            (await servicio.listarMaterias()).map((m) => m.id),
            contains(materia.id),
          );
        },
      );

      test('R5 también la protege la base de datos si se salta el servicio, y '
          'una materia sin pendientes se elimina con su historial', () async {
        final sufijo = DateTime.now().microsecondsSinceEpoch;
        final materia = await servicio.registrarMateria(
          'Prueba R5 base $sufijo',
        );
        materiasCreadas.add(materia.id);
        final entrega = await servicio.registrarEntrega(
          materiaId: materia.id,
          titulo: 'Taller',
          fechaLimite: DateTime(2026, 12, 8),
        );

        // Borrado directo con la clave pública: la base lo ignora.
        final borradas = await cliente
            .from('materias')
            .delete()
            .eq('id', materia.id)
            .select();
        expect(borradas, isEmpty);

        // Completada la única entrega, la materia ya se puede eliminar.
        await servicio.completarEntrega(entrega.id);
        await servicio.eliminarMateria(materia.id);
        expect(
          (await servicio.listarMaterias()).map((m) => m.id),
          isNot(contains(materia.id)),
        );
      });
    },
  );

  group('Servicio no disponible (no necesita Supabase real)', () {
    test('si no hay conexión, avisa con un mensaje comprensible', () async {
      // Puerto cerrado: simula que el servidor no responde.
      final clienteSinServidor = SupabaseClient(
        'http://127.0.0.1:9',
        'clave-de-prueba',
      );
      final servicio = ServicioEntregas(
        RepositorioSupabase(clienteSinServidor),
        RelojFijo(DateTime(2026, 12, 6, 15, 0)),
      );

      await expectLater(
        servicio.pendientes(),
        throwsA(
          isA<ServicioNoDisponibleException>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('No se pudo conectar'),
          ),
        ),
      );
    });
  });
}
