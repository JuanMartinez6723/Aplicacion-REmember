import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/controlador_entregas.dart';
import 'package:recordatorios_entregas/app/pantalla_inicio.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

const String _mensajeSinConexion =
    'No se pudo conectar con el servidor. Revisa tu conexión a internet e '
    'inténtalo de nuevo.';

/// Repositorio que simula un servicio externo caído.
class _RepositorioSinServicio extends RepositorioEnMemoria {
  @override
  Future<List<Materia>> listarMaterias() {
    return Future.error(
      const ServicioNoDisponibleException(_mensajeSinConexion),
    );
  }

  @override
  Future<List<Entrega>> listarEntregas() {
    return Future.error(
      const ServicioNoDisponibleException(_mensajeSinConexion),
    );
  }
}

/// Repositorio que puede estar caído y volver a funcionar (falla temporal).
class _RepositorioIntermitente extends RepositorioEnMemoria {
  bool caido = false;

  @override
  Future<List<Materia>> listarMaterias() {
    if (caido) {
      return Future.error(
        const ServicioNoDisponibleException(_mensajeSinConexion),
      );
    }
    return super.listarMaterias();
  }

  @override
  Future<List<Entrega>> listarEntregas() {
    if (caido) {
      return Future.error(
        const ServicioNoDisponibleException(_mensajeSinConexion),
      );
    }
    return super.listarEntregas();
  }
}

/// Repositorio cuya actualización se queda en espera hasta que la prueba la
/// libera, y que cuenta cuántas actualizaciones recibió.
class _RepositorioLento extends RepositorioEnMemoria {
  Completer<void>? pausa;
  int actualizaciones = 0;

  @override
  Future<Entrega> actualizarEntrega(Entrega entrega) async {
    actualizaciones++;
    if (pausa != null) await pausa!.future;
    return super.actualizarEntrega(entrega);
  }
}

Future<void> _mostrarPantalla(
  WidgetTester tester,
  ServicioEntregas servicio, {
  ValueNotifier<ThemeMode>? modoTema,
  Size tamano = const Size(800, 1400),
}) async {
  // Pantalla alta para que el detalle y el formulario se vean completos. Con
  // menos de 900 px de ancho la barra lateral es un menú desplegable.
  tester.view.physicalSize = tamano;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final controlador = ControladorEntregas(servicio);
  await tester.pumpWidget(
    MaterialApp(
      home: PantallaInicio(
        controlador: controlador,
        modoTema: modoTema ?? ValueNotifier(ThemeMode.dark),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Abre la barra lateral con el botón de menú.
Future<void> _abrirBarra(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Abrir menú'));
  await tester.pumpAndSettle();
}

/// Toca la barra de búsqueda para desplegar las opciones de filtrado.
Future<void> _abrirFiltros(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('campo-busqueda')));
  await tester.pumpAndSettle();
}

/// Cierra la barra lateral tocando fuera de ella.
Future<void> _cerrarBarra(WidgetTester tester) async {
  await tester.tapAt(const Offset(780, 700));
  await tester.pumpAndSettle();
}

/// Toca la entrega en la lista para abrir su pantalla de detalle.
Future<void> _abrirDetalle(WidgetTester tester, String titulo) async {
  await tester.tap(find.text(titulo));
  await tester.pumpAndSettle();
}

void main() {
  late RelojFijo reloj;
  late ServicioEntregas servicio;

  // "Ahora" fijo: 6 de diciembre de 2026, 3:00 p. m.
  setUp(() {
    reloj = RelojFijo(DateTime(2026, 12, 6, 15, 0));
    servicio = ServicioEntregas(RepositorioEnMemoria(), reloj);
  });

  testWidgets('muestra las entregas pendientes con su materia y su plazo', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );

    await _mostrarPantalla(tester, servicio);

    expect(find.text('Taller 1'), findsOneWidget);
    expect(find.text('Cálculo'), findsOneWidget);
    expect(find.text('Vence mañana'), findsOneWidget);
    expect(find.text('1 pendiente'), findsOneWidget);
  });

  testWidgets('sin entregas muestra un mensaje que invita a registrar', (
    tester,
  ) async {
    await _mostrarPantalla(tester, servicio);

    expect(find.text('No tienes entregas pendientes'), findsOneWidget);
  });

  testWidgets('completar una entrega la saca de los pendientes', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );
    await _mostrarPantalla(tester, servicio);

    await _abrirDetalle(tester, 'Taller 1');
    await tester.tap(find.text('Completar entrega'));
    await tester.pumpAndSettle();
    expect(find.text('¿Marcar como completada?'), findsOneWidget);

    await tester.tap(find.text('Sí, completar'));
    await tester.pumpAndSettle();

    expect(find.text('Taller 1'), findsNothing);
    expect(find.text('Entrega completada'), findsOneWidget);
    expect(find.text('No tienes entregas pendientes'), findsOneWidget);
  });

  testWidgets(
    'si el servicio no está disponible, lo explica y permite reintentar',
    (tester) async {
      final servicioCaido = ServicioEntregas(_RepositorioSinServicio(), reloj);

      await _mostrarPantalla(tester, servicioCaido);

      expect(find.text(_mensajeSinConexion), findsOneWidget);
      expect(find.text('Reintentar'), findsOneWidget);
    },
  );

  testWidgets(
    'al reintentar con el servicio recuperado, se cargan las entregas',
    (tester) async {
      final repositorio = _RepositorioIntermitente();
      final servicioIntermitente = ServicioEntregas(repositorio, reloj);
      final materia = await servicioIntermitente.registrarMateria('Cálculo');
      await servicioIntermitente.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );
      repositorio.caido = true;

      await _mostrarPantalla(tester, servicioIntermitente);
      expect(find.text(_mensajeSinConexion), findsOneWidget);
      expect(find.text('Taller 1'), findsNothing);

      // El servicio vuelve a estar disponible y la persona pulsa "Reintentar".
      repositorio.caido = false;
      await tester.tap(find.text('Reintentar'));
      await tester.pumpAndSettle();

      expect(find.text(_mensajeSinConexion), findsNothing);
      expect(find.text('Reintentar'), findsNothing);
      expect(find.text('Taller 1'), findsOneWidget);
      expect(find.text('Cálculo'), findsOneWidget);
    },
  );

  testWidgets(
    'mientras se completa una entrega, su botón queda deshabilitado y no se '
    'repite la petición',
    (tester) async {
      final repositorio = _RepositorioLento();
      final servicioLento = ServicioEntregas(repositorio, reloj);
      final materia = await servicioLento.registrarMateria('Cálculo');
      await servicioLento.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );
      await _mostrarPantalla(tester, servicioLento);

      await _abrirDetalle(tester, 'Taller 1');
      repositorio.pausa = Completer<void>();
      await tester.tap(find.text('Completar entrega'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sí, completar'));
      // La petición arrancó y sigue en espera.
      await tester.pump(const Duration(milliseconds: 500));

      final boton = tester.widget<FilledButton>(
        find.byKey(const Key('boton-completar')),
      );
      expect(boton.onPressed, isNull);

      repositorio.pausa!.complete();
      await tester.pumpAndSettle();

      expect(repositorio.actualizaciones, 1);
      expect(find.text('Entrega completada'), findsOneWidget);
      expect(find.text('Taller 1'), findsNothing);
    },
  );

  testWidgets('la tarjeta muestra la importancia de la entrega', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
      importancia: Importancia.alta,
    );

    await _mostrarPantalla(tester, servicio);

    expect(find.text('Alta'), findsOneWidget);
  });

  testWidgets(
    'editar muestra la descripción y la importancia guardadas y permite '
    'cambiarlas',
    (tester) async {
      final materia = await servicio.registrarMateria('Cálculo');
      await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
        descripcion: 'Leer el capítulo 3',
        importancia: Importancia.alta,
      );
      await _mostrarPantalla(tester, servicio);

      await _abrirDetalle(tester, 'Taller 1');
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      expect(find.text('Editar entrega'), findsOneWidget);
      expect(find.text('Leer el capítulo 3'), findsOneWidget);
      final alta = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Alta'),
      );
      expect(alta.selected, isTrue);

      await tester.enterText(
        find.byType(TextField).at(1),
        'Leer el capítulo 4',
      );
      await tester.tap(find.widgetWithText(ChoiceChip, 'Baja'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      final guardada = (await servicio.pendientes()).single;
      expect(guardada.descripcion, 'Leer el capítulo 4');
      expect(guardada.importancia, Importancia.baja);
    },
  );

  testWidgets(
    'en una entrega sin importancia elegida, el formulario marca Media',
    (tester) async {
      final materia = await servicio.registrarMateria('Cálculo');
      await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );
      await _mostrarPantalla(tester, servicio);

      await _abrirDetalle(tester, 'Taller 1');
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      final media = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Media'),
      );
      expect(media.selected, isTrue);
    },
  );

  testWidgets('las tarjetas ya no tienen botón de completar', (tester) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );

    await _mostrarPantalla(tester, servicio);

    expect(find.byTooltip('Marcar como completada'), findsNothing);
    expect(find.text('Completar entrega'), findsNothing);
  });

  testWidgets(
    'al tocar una entrega se abre su detalle con toda la información',
    (tester) async {
      final materia = await servicio.registrarMateria('Cálculo');
      await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
        descripcion: 'Leer el capítulo 3',
        importancia: Importancia.alta,
      );
      await _mostrarPantalla(tester, servicio);

      await _abrirDetalle(tester, 'Taller 1');

      expect(find.text('Detalle de la entrega'), findsOneWidget);
      expect(find.text('Taller 1'), findsOneWidget);
      expect(find.text('Cálculo'), findsOneWidget);
      expect(find.text('Vence mañana'), findsOneWidget);
      expect(find.text('Alta'), findsOneWidget);
      expect(find.text('Leer el capítulo 3'), findsOneWidget);
      expect(find.text('Completar entrega'), findsOneWidget);
      expect(find.text('Editar'), findsOneWidget);
      expect(find.text('Eliminar'), findsOneWidget);
    },
  );

  testWidgets('sin descripción, el detalle lo indica', (tester) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );
    await _mostrarPantalla(tester, servicio);

    await _abrirDetalle(tester, 'Taller 1');

    expect(find.text('Sin descripción'), findsOneWidget);
    expect(find.text('Media'), findsOneWidget);
  });

  testWidgets('eliminar una entrega pide confirmación y la quita de la lista', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );
    await _mostrarPantalla(tester, servicio);
    await _abrirDetalle(tester, 'Taller 1');

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar esta entrega?'), findsOneWidget);

    await tester.tap(find.text('Sí, eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Entrega eliminada'), findsOneWidget);
    expect(find.text('Taller 1'), findsNothing);
    expect(find.text('No tienes entregas pendientes'), findsOneWidget);
    expect(await servicio.pendientes(), isEmpty);
  });

  testWidgets('si se cancela la confirmación, la entrega no se elimina', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );
    await _mostrarPantalla(tester, servicio);
    await _abrirDetalle(tester, 'Taller 1');

    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('Detalle de la entrega'), findsOneWidget);
    expect(find.text('Entrega eliminada'), findsNothing);
    expect((await servicio.pendientes()).length, 1);
  });

  testWidgets('el interruptor de tema de la barra lateral cambia el modo', (
    tester,
  ) async {
    final modoTema = ValueNotifier(ThemeMode.dark);

    await _mostrarPantalla(tester, servicio, modoTema: modoTema);
    await _abrirBarra(tester);
    await tester.tap(find.byKey(const Key('interruptor-tema')));
    await tester.pumpAndSettle();

    expect(modoTema.value, ThemeMode.light);
  });

  testWidgets('la pantalla principal da la bienvenida y explica la lista', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller 1',
      fechaLimite: DateTime(2026, 12, 7, 10, 0),
    );

    await _mostrarPantalla(tester, servicio);

    expect(find.text('¡Hola! Bienvenido a tus entregas'), findsOneWidget);
    expect(find.text('Estas son tus tareas más cercanas'), findsOneWidget);
  });

  testWidgets('el logo de REmember está arriba a la izquierda', (tester) async {
    await _mostrarPantalla(tester, servicio);

    expect(find.text('REmember'), findsOneWidget);
    // El logo queda junto al botón de menú, a la izquierda del título.
    final logo = tester.getTopLeft(find.text('REmember'));
    final titulo = tester.getTopLeft(find.text('Mis entregas'));
    expect(logo.dx, lessThan(titulo.dx));
    expect(logo.dy, lessThan(100));
  });

  testWidgets('en pantallas angostas el logo se reduce al ícono', (
    tester,
  ) async {
    await _mostrarPantalla(tester, servicio, tamano: const Size(400, 800));

    expect(find.text('REmember'), findsNothing);
    expect(find.byIcon(Icons.alarm_on_rounded), findsOneWidget);
    expect(find.text('Mis entregas'), findsOneWidget);
  });

  group('Barra lateral', () {
    Future<void> sembrar() async {
      final calculo = await servicio.registrarMateria('Cálculo');
      final fisica = await servicio.registrarMateria('Física');
      await servicio.registrarEntrega(
        materiaId: calculo.id,
        titulo: 'Taller de cálculo',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
        importancia: Importancia.alta,
      );
      await servicio.registrarEntrega(
        materiaId: fisica.id,
        titulo: 'Informe de física',
        fechaLimite: DateTime(2026, 12, 20, 10, 0),
        descripcion: 'Entregar en PDF',
        importancia: Importancia.baja,
      );
    }

    testWidgets('trae navegación, búsqueda, filtros y tema', (tester) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);

      expect(find.byKey(const Key('nav-pendientes')), findsOneWidget);
      expect(find.byKey(const Key('nav-completadas')), findsOneWidget);
      expect(find.byKey(const Key('campo-busqueda')), findsOneWidget);
      expect(find.byKey(const Key('interruptor-tema')), findsOneWidget);

      // Las opciones de filtrado no se ven hasta tocar la búsqueda.
      expect(find.widgetWithText(ChoiceChip, 'Alta'), findsNothing);
      expect(find.widgetWithText(ChoiceChip, 'Hoy'), findsNothing);

      await _abrirFiltros(tester);
      expect(find.widgetWithText(ChoiceChip, 'Cálculo'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Física'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Alta'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Media'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Baja'), findsOneWidget);
      expect(find.widgetWithText(ChoiceChip, 'Hoy'), findsOneWidget);
      expect(
        find.widgetWithText(ChoiceChip, 'Próximos 7 días'),
        findsOneWidget,
      );
      expect(find.widgetWithText(ChoiceChip, 'Vencidas'), findsOneWidget);
      expect(find.byKey(const Key('interruptor-tema')), findsOneWidget);
    });

    testWidgets(
      'la búsqueda no distingue mayúsculas ni tildes y se muestra fuera de '
      'la barra',
      (tester) async {
        await sembrar();
        await _mostrarPantalla(tester, servicio);

        await _abrirBarra(tester);
        await tester.enterText(
          find.byKey(const Key('campo-busqueda')),
          'FISICA',
        );
        await tester.pumpAndSettle();
        await _cerrarBarra(tester);

        expect(find.text('Informe de física'), findsOneWidget);
        expect(find.text('Taller de cálculo'), findsNothing);
        expect(find.text('Búsqueda: "FISICA"'), findsOneWidget);
        expect(find.text('Mostrando 1 de 2'), findsOneWidget);
      },
    );

    testWidgets('la búsqueda también mira la descripción', (tester) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await tester.enterText(find.byKey(const Key('campo-busqueda')), 'pdf');
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);

      expect(find.text('Informe de física'), findsOneWidget);
      expect(find.text('Taller de cálculo'), findsNothing);
    });

    testWidgets('filtra por importancia', (tester) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await _abrirFiltros(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Alta'));
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);

      expect(find.text('Taller de cálculo'), findsOneWidget);
      expect(find.text('Informe de física'), findsNothing);
      expect(find.text('Importancia: Alta'), findsOneWidget);
    });

    testWidgets('filtra por materia y se puede quitar tocando la etiqueta', (
      tester,
    ) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await _abrirFiltros(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Física'));
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);
      expect(find.text('Taller de cálculo'), findsNothing);
      expect(find.text('Materia: Física'), findsOneWidget);

      // El icono de cerrar de la etiqueta quita solo ese filtro.
      await tester.tap(find.byTooltip('Quitar filtro'));
      await tester.pumpAndSettle();
      expect(find.text('Taller de cálculo'), findsOneWidget);
      expect(find.text('Informe de física'), findsOneWidget);
    });

    testWidgets('filtra por plazo: vence hoy, próximos 7 días y vencidas', (
      tester,
    ) async {
      await sembrar();
      final materia = (await servicio.listarMaterias()).first;
      await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Quiz de hoy',
        fechaLimite: DateTime(2026, 12, 6, 20, 0),
      );
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await _abrirFiltros(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Hoy'));
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);
      expect(find.text('Quiz de hoy'), findsOneWidget);
      expect(find.text('Taller de cálculo'), findsNothing);

      await _abrirBarra(tester);
      await _abrirFiltros(tester);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Próximos 7 días'));
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);
      expect(find.text('Quiz de hoy'), findsOneWidget);
      expect(find.text('Taller de cálculo'), findsOneWidget);
      expect(find.text('Informe de física'), findsNothing);
    });

    testWidgets('sin coincidencias lo explica y permite limpiar los filtros', (
      tester,
    ) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await tester.enterText(find.byKey(const Key('campo-busqueda')), 'zzz');
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);
      expect(find.text('Ninguna entrega coincide'), findsOneWidget);

      await tester.tap(find.byKey(const Key('limpiar-filtros-lista')));
      await tester.pumpAndSettle();

      expect(find.text('Ninguna entrega coincide'), findsNothing);
      expect(find.text('Taller de cálculo'), findsOneWidget);
      expect(find.text('Informe de física'), findsOneWidget);

      // El campo de búsqueda de la barra también quedó vacío.
      await _abrirBarra(tester);
      final campo = tester.widget<TextField>(
        find.byKey(const Key('campo-busqueda')),
      );
      expect(campo.controller!.text, isEmpty);
    });

    testWidgets('la búsqueda se conserva al cerrar y volver a abrir la barra', (
      tester,
    ) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await tester.enterText(find.byKey(const Key('campo-busqueda')), 'taller');
      await tester.pumpAndSettle();
      await _cerrarBarra(tester);
      await _abrirBarra(tester);

      final campo = tester.widget<TextField>(
        find.byKey(const Key('campo-busqueda')),
      );
      expect(campo.controller!.text, 'taller');
    });

    testWidgets(
      'en pantallas anchas empieza abierta y se recoge con el botón',
      (tester) async {
        await sembrar();

        await _mostrarPantalla(tester, servicio, tamano: const Size(1300, 900));

        expect(find.byKey(const Key('campo-busqueda')), findsOneWidget);
        expect(find.byKey(const Key('nav-completadas')), findsOneWidget);
        expect(find.text('Taller de cálculo'), findsOneWidget);

        await tester.tap(find.byTooltip('Cerrar menú'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('campo-busqueda')), findsNothing);
        expect(find.text('Taller de cálculo'), findsOneWidget);

        await tester.tap(find.byTooltip('Abrir menú'));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('campo-busqueda')), findsOneWidget);
      },
    );

    testWidgets('desde la barra se llega a Gestionar materias y a la ayuda', (
      tester,
    ) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);

      await _abrirBarra(tester);
      await tester.tap(find.byKey(const Key('nav-materias')));
      await tester.pumpAndSettle();
      expect(find.text('Gestionar materias'), findsOneWidget);
      expect(find.text('Cálculo'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Al volver, el panel quedó cerrado y se puede abrir otra vez.
      await _abrirBarra(tester);
      await tester.tap(find.byKey(const Key('nav-ayuda')));
      await tester.pumpAndSettle();
      expect(find.text('Reglas que aplica'), findsOneWidget);
    });

    testWidgets(
      'el calendario se abre desde la barra y muestra el mes actual',
      (tester) async {
        await sembrar();
        await _mostrarPantalla(tester, servicio);

        await _abrirBarra(tester);
        await tester.tap(find.byKey(const Key('nav-calendario')));
        await tester.pumpAndSettle();

        expect(find.text('Calendario'), findsOneWidget);
        expect(find.text('Fechas límite por día'), findsOneWidget);
        expect(find.text('Diciembre 2026'), findsOneWidget);
        expect(find.byKey(const Key('marca-2026-12-07')), findsOneWidget);
        // Se puede registrar una entrega desde el calendario.
        expect(find.text('Nueva entrega'), findsOneWidget);
      },
    );

    testWidgets('el botón atrás del celular cierra el menú y luego vuelve a '
        'Pendientes', (tester) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);
      await _abrirBarra(tester);
      await tester.tap(find.byKey(const Key('nav-calendario')));
      await tester.pumpAndSettle();
      expect(find.text('Fechas límite por día'), findsOneWidget);

      // Atrás desde el calendario: vuelve a Pendientes, no sale de la app.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Fechas límite por día'), findsNothing);
      expect(find.text('Mis entregas'), findsOneWidget);

      // Atrás con el menú abierto: solo lo cierra.
      await _abrirBarra(tester);
      expect(find.byKey(const Key('campo-busqueda')), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campo-busqueda')), findsNothing);
      expect(find.text('Mis entregas'), findsOneWidget);
    });

    testWidgets('el mismo botón abre y cierra la barra en el celular', (
      tester,
    ) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);
      expect(find.byKey(const Key('campo-busqueda')), findsNothing);

      await _abrirBarra(tester);
      expect(find.byKey(const Key('campo-busqueda')), findsOneWidget);

      await tester.tap(find.byTooltip('Cerrar menú'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campo-busqueda')), findsNothing);
    });

    testWidgets('la lista se filtra en tiempo real, letra por letra', (
      tester,
    ) async {
      await sembrar();
      await _mostrarPantalla(tester, servicio);
      await _abrirBarra(tester);

      await tester.enterText(find.byKey(const Key('campo-busqueda')), 'a');
      await tester.pump();
      // Sin cerrar la barra ni confirmar, la lista ya se filtró.
      expect(find.text('Taller de cálculo'), findsOneWidget);
      expect(find.text('Informe de física'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('campo-busqueda')), 'inf');
      await tester.pump();
      expect(find.text('Taller de cálculo'), findsNothing);
      expect(find.text('Informe de física'), findsOneWidget);
    });
  });

  group('Completadas', () {
    Future<Entrega> completar({String? descripcion}) async {
      final materia = await servicio.registrarMateria('Cálculo');
      final entrega = await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
        descripcion: descripcion,
      );
      return servicio.completarEntrega(entrega.id);
    }

    Future<void> irACompletadas(WidgetTester tester) async {
      await _abrirBarra(tester);
      await tester.tap(find.byKey(const Key('nav-completadas')));
      await tester.pumpAndSettle();
    }

    testWidgets('lista lo completado esta semana y cierra la barra', (
      tester,
    ) async {
      await completar();
      await _mostrarPantalla(tester, servicio);

      await irACompletadas(tester);

      expect(find.text('Completadas'), findsOneWidget);
      expect(find.text('Taller 1'), findsOneWidget);
      expect(find.text('Completada hoy'), findsOneWidget);
      expect(find.text('1 en los últimos 7 días'), findsOneWidget);
      expect(find.byKey(const Key('campo-busqueda')), findsNothing);
      expect(find.text('Nueva entrega'), findsNothing);
    });

    testWidgets('al tocar una completada se despliega toda su información', (
      tester,
    ) async {
      await completar(descripcion: 'Leer el capítulo 3');
      await _mostrarPantalla(tester, servicio);
      await irACompletadas(tester);
      expect(find.text('Leer el capítulo 3'), findsNothing);

      await tester.tap(find.text('Taller 1'));
      await tester.pumpAndSettle();

      expect(find.text('Leer el capítulo 3'), findsOneWidget);
      expect(find.text('Fecha límite'), findsOneWidget);
      expect(find.text('Completada el'), findsOneWidget);

      // Tocarla otra vez la recoge.
      await tester.tap(find.text('Taller 1'));
      await tester.pumpAndSettle();
      expect(find.text('Leer el capítulo 3'), findsNothing);
    });

    testWidgets('no muestra lo completado hace más de 7 días', (tester) async {
      await completar();
      reloj.avanzarA(DateTime(2026, 12, 15, 9, 0));
      await _mostrarPantalla(tester, servicio);

      await irACompletadas(tester);

      expect(find.text('Taller 1'), findsNothing);
      expect(find.text('Aún no hay entregas completadas'), findsOneWidget);
    });

    testWidgets('una entrega completada sale de pendientes y aparece aquí', (
      tester,
    ) async {
      final materia = await servicio.registrarMateria('Cálculo');
      await servicio.registrarEntrega(
        materiaId: materia.id,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10, 0),
      );
      await _mostrarPantalla(tester, servicio);
      await _abrirDetalle(tester, 'Taller 1');
      await tester.tap(find.text('Completar entrega'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sí, completar'));
      await tester.pumpAndSettle();
      expect(find.text('No tienes entregas pendientes'), findsOneWidget);

      await irACompletadas(tester);

      expect(find.text('Taller 1'), findsOneWidget);
      expect(find.text('Completada hoy'), findsOneWidget);
    });
  });
}
