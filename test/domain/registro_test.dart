import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/registro.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

/// Riesgo que cubren: que el diagnóstico no sea posible (sin registros de lo
/// que pasó) o que los registros filtren datos de la persona usuaria.
void main() {
  late RegistroEnMemoria registro;
  late ServicioEntregas servicio;

  const tituloPrivado = 'Informe confidencial de laboratorio';
  const materiaPrivada = 'Materia muy personal';

  setUp(() {
    registro = RegistroEnMemoria();
    servicio = ServicioEntregas(
      RepositorioEnMemoria(),
      RelojFijo(DateTime(2026, 12, 6, 15, 0)),
      registro: registro,
    );
  });

  test('registrar una entrega deja un registro con su identificador', () async {
    final materia = await servicio.registrarMateria(materiaPrivada);
    final entrega = await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: tituloPrivado,
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );

    expect(
      registro.entradas.any(
        (e) =>
            e.nivel == NivelRegistro.info &&
            e.evento == 'entrega_registrada' &&
            e.datos['entregaId'] == entrega.id,
      ),
      isTrue,
    );
  });

  test('una regla rechazada se registra con su código (R1)', () async {
    final materia = await servicio.registrarMateria(materiaPrivada);

    await expectLater(
      servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: tituloPrivado,
        fechaLimite: DateTime(2026, 12, 5, 10, 0),
      ),
      throwsA(isA<ReglaDeNegocioException>()),
    );

    expect(
      registro.entradas.any(
        (e) =>
            e.nivel == NivelRegistro.advertencia &&
            e.evento == 'regla_rechazada' &&
            e.datos['regla'] == 'R1',
      ),
      isTrue,
    );
  });

  test('una entrega repetida se registra con su código (R2)', () async {
    final materia = await servicio.registrarMateria(materiaPrivada);
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: tituloPrivado,
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );

    await expectLater(
      servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: tituloPrivado,
        fechaLimite: DateTime(2026, 12, 8, 10, 0),
      ),
      throwsA(isA<ReglaDeNegocioException>()),
    );

    expect(
      registro.entradas.any(
        (e) => e.evento == 'regla_rechazada' && e.datos['regla'] == 'R2',
      ),
      isTrue,
    );
  });

  test('completar dos veces se registra con su código (R3)', () async {
    final materia = await servicio.registrarMateria(materiaPrivada);
    final entrega = await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: tituloPrivado,
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );
    await servicio.completarEntrega(entrega.id);

    await expectLater(
      servicio.completarEntrega(entrega.id),
      throwsA(isA<ReglaDeNegocioException>()),
    );

    expect(
      registro.entradas.any(
        (e) =>
            e.evento == 'entrega_completada' &&
            e.datos['entregaId'] == entrega.id,
      ),
      isTrue,
    );
    expect(
      registro.entradas.any(
        (e) => e.evento == 'regla_rechazada' && e.datos['regla'] == 'R3',
      ),
      isTrue,
    );
  });

  test(
    'eliminar una entrega pendiente deja un registro con su identificador',
    () async {
      final materia = await servicio.registrarMateria(materiaPrivada);
      final entrega = await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: tituloPrivado,
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );

      await servicio.eliminarEntrega(entrega.id);

      expect(
        registro.entradas.any(
          (e) =>
              e.nivel == NivelRegistro.info &&
              e.evento == 'entrega_eliminada' &&
              e.datos['entregaId'] == entrega.id,
        ),
        isTrue,
      );
      expect(registro.texto, isNot(contains(tituloPrivado)));
    },
  );

  test(
    'eliminar una entrega completada se registra con su código (R4)',
    () async {
      final materia = await servicio.registrarMateria(materiaPrivada);
      final entrega = await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: tituloPrivado,
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );
      await servicio.completarEntrega(entrega.id);

      await expectLater(
        servicio.eliminarEntrega(entrega.id),
        throwsA(isA<ReglaDeNegocioException>()),
      );

      expect(
        registro.entradas.any(
          (e) =>
              e.nivel == NivelRegistro.advertencia &&
              e.evento == 'regla_rechazada' &&
              e.datos['regla'] == 'R4',
        ),
        isTrue,
      );
      expect(
        registro.entradas.any((e) => e.evento == 'entrega_eliminada'),
        isFalse,
      );
    },
  );

  test('los registros nunca contienen títulos, descripciones ni nombres de materias', () async {
    final materia = await servicio.registrarMateria(materiaPrivada);
    final entrega = await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: tituloPrivado,
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );
    // Se provocan los rechazos de R1, R2 y R3 y se editan y completan datos.
    await servicio
        .registrarEntrega(
          materiaId: materia.id,
          titulo: 'Otra entrega',
          fechaLimite: DateTime(2026, 12, 5, 10, 0),
        )
        .then((_) {}, onError: (_) {});
    await servicio
        .registrarEntrega(
          materiaId: materia.id,
          titulo: tituloPrivado,
          fechaLimite: DateTime(2026, 12, 8, 10, 0),
        )
        .then((_) {}, onError: (_) {});
    await servicio.editarEntrega(
      entrega.id,
      titulo: 'Titulo nuevo privado',
      descripcion: 'Descripcion privada',
    );
    await servicio.completarEntrega(entrega.id);
    await servicio.completarEntrega(entrega.id).then((_) {}, onError: (_) {});

    final todo = registro.texto;
    expect(registro.entradas, isNotEmpty);
    expect(todo, isNot(contains(tituloPrivado)));
    expect(todo, isNot(contains(materiaPrivada)));
    expect(todo, isNot(contains('Otra entrega')));
    expect(todo, isNot(contains('Titulo nuevo privado')));
    expect(todo, isNot(contains('Descripcion privada')));
  });

  test('R5 rechazada y materia eliminada se registran sin nombres', () async {
    final materia = await servicio.registrarMateria(materiaPrivada);
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: tituloPrivado,
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );

    await expectLater(
      servicio.eliminarMateria(materia.id),
      throwsA(isA<ReglaDeNegocioException>()),
    );
    expect(
      registro.entradas.any(
        (e) =>
            e.nivel == NivelRegistro.advertencia &&
            e.evento == 'regla_rechazada' &&
            e.datos['regla'] == 'R5',
      ),
      isTrue,
    );

    final otra = await servicio.registrarMateria('Otra materia privada');
    await servicio.renombrarMateria(otra.id, 'Nombre nuevo privado');
    await servicio.eliminarMateria(otra.id);
    final eventos = registro.entradas.map((e) => e.evento);
    expect(eventos, containsAll(['materia_renombrada', 'materia_eliminada']));

    final todo = registro.entradas
        .map((e) => '${e.evento} ${e.datos}')
        .join(' ');
    for (final privado in [
      tituloPrivado,
      materiaPrivada,
      'Otra materia privada',
      'Nombre nuevo privado',
    ]) {
      expect(todo, isNot(contains(privado)));
    }
  });
}
