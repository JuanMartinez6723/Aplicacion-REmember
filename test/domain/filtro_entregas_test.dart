import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/domain/filtro_entregas.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';

Entrega _entrega(
  String id, {
  String titulo = 'Taller',
  String materiaId = 'm1',
  DateTime? fecha,
  Importancia importancia = Importancia.media,
  String? descripcion,
}) {
  return Entrega(
    id: id,
    materiaId: materiaId,
    titulo: titulo,
    fechaLimite: fecha ?? DateTime(2026, 12, 10, 10, 0),
    importancia: importancia,
    descripcion: descripcion,
  );
}

List<String> _ids(List<Entrega> entregas) => entregas.map((e) => e.id).toList();

void main() {
  // "Ahora" fijo: 6 de diciembre de 2026, 3:00 p. m.
  final ahora = DateTime(2026, 12, 6, 15, 0);

  group('Búsqueda por texto', () {
    final lista = [
      _entrega('1', titulo: 'Taller de Cálculo'),
      _entrega('2', titulo: 'Informe', descripcion: 'Entregar en PDF'),
      _entrega('3', titulo: 'Quiz de física'),
    ];

    test('sin filtros devuelve todo en el mismo orden', () {
      final resultado = FiltroEntregas.ninguno.aplicar(lista, ahora);
      expect(_ids(resultado), ['1', '2', '3']);
    });

    test('no distingue mayúsculas, tildes ni espacios sobrantes', () {
      const filtro = FiltroEntregas(texto: '  CALCULO ');
      expect(_ids(filtro.aplicar(lista, ahora)), ['1']);
    });

    test('también busca en la descripción', () {
      const filtro = FiltroEntregas(texto: 'pdf');
      expect(_ids(filtro.aplicar(lista, ahora)), ['2']);
    });

    test('un texto que no aparece no devuelve nada', () {
      const filtro = FiltroEntregas(texto: 'química');
      expect(filtro.aplicar(lista, ahora), isEmpty);
    });

    test('un texto de solo espacios no filtra', () {
      const filtro = FiltroEntregas(texto: '   ');
      expect(filtro.aplicar(lista, ahora).length, 3);
      expect(filtro.hayFiltros(), isFalse);
    });
  });

  group('Materia e importancia', () {
    final lista = [
      _entrega('1', materiaId: 'm1', importancia: Importancia.alta),
      _entrega('2', materiaId: 'm2', importancia: Importancia.alta),
      _entrega('3', materiaId: 'm1', importancia: Importancia.baja),
    ];

    test('filtra por materia', () {
      const filtro = FiltroEntregas(materiaId: 'm1');
      expect(_ids(filtro.aplicar(lista, ahora)), ['1', '3']);
    });

    test('filtra por importancia', () {
      const filtro = FiltroEntregas(importancia: Importancia.alta);
      expect(_ids(filtro.aplicar(lista, ahora)), ['1', '2']);
    });

    test('los filtros se combinan: se debe cumplir todo a la vez', () {
      const filtro = FiltroEntregas(
        materiaId: 'm1',
        importancia: Importancia.alta,
      );
      expect(_ids(filtro.aplicar(lista, ahora)), ['1']);
    });
  });

  group('Rango de plazo', () {
    final lista = [
      _entrega('vencida', fecha: DateTime(2026, 12, 6, 14, 0)),
      _entrega('justo-ahora', fecha: DateTime(2026, 12, 6, 15, 0)),
      _entrega('hoy', fecha: DateTime(2026, 12, 6, 20, 0)),
      _entrega('manana', fecha: DateTime(2026, 12, 7, 10, 0)),
      _entrega('en-7-dias', fecha: DateTime(2026, 12, 13, 15, 0)),
      _entrega('pasado-7-dias', fecha: DateTime(2026, 12, 13, 15, 1)),
    ];

    test('hoy: solo lo que vence hoy y todavía no venció', () {
      const filtro = FiltroEntregas(periodo: PeriodoFiltro.hoy);
      expect(_ids(filtro.aplicar(lista, ahora)), ['hoy']);
    });

    test(
      'próximos 7 días: incluye exactamente 7 días y excluye un minuto más',
      () {
        const filtro = FiltroEntregas(periodo: PeriodoFiltro.proximos7);
        expect(_ids(filtro.aplicar(lista, ahora)), [
          'hoy',
          'manana',
          'en-7-dias',
        ]);
      },
    );

    test('vencidas: incluye la que vence exactamente ahora', () {
      const filtro = FiltroEntregas(periodo: PeriodoFiltro.vencidas);
      expect(_ids(filtro.aplicar(lista, ahora)), ['vencida', 'justo-ahora']);
    });

    test('conPeriodo: false ignora el rango (vista de completadas)', () {
      const filtro = FiltroEntregas(periodo: PeriodoFiltro.hoy);
      expect(filtro.aplicar(lista, ahora, conPeriodo: false).length, 6);
    });
  });

  group('Estado del filtro', () {
    test('cuenta los filtros activos y el rango solo si se pide', () {
      const filtro = FiltroEntregas(
        texto: 'a',
        materiaId: 'm1',
        importancia: Importancia.alta,
        periodo: PeriodoFiltro.hoy,
      );
      expect(filtro.cantidadActivos(), 4);
      expect(filtro.cantidadActivos(conPeriodo: false), 3);
      expect(FiltroEntregas.ninguno.hayFiltros(), isFalse);
    });

    test('copiarCon cambia solo lo indicado y null quita un filtro', () {
      const filtro = FiltroEntregas(
        materiaId: 'm1',
        importancia: Importancia.alta,
      );

      final sinMateria = filtro.copiarCon(materiaId: null);
      expect(sinMateria.materiaId, isNull);
      expect(sinMateria.importancia, Importancia.alta);

      final conTexto = filtro.copiarCon(texto: 'hola');
      expect(conTexto.texto, 'hola');
      expect(conTexto.materiaId, 'm1');
    });
  });
}
