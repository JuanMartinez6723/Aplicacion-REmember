import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/controlador_entregas.dart';
import 'package:recordatorios_entregas/app/pantalla_pendientes.dart';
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
}) async {
  // Pantalla alta para que el detalle y el formulario se vean completos.
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final controlador = ControladorEntregas(servicio);
  await tester.pumpWidget(
    MaterialApp(
      home: PantallaPendientes(
        controlador: controlador,
        modoTema: modoTema ?? ValueNotifier(ThemeMode.dark),
      ),
    ),
  );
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

  testWidgets('muestra las entregas pendientes con su materia y su plazo',
      (tester) async {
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

  testWidgets('sin entregas muestra un mensaje que invita a registrar',
      (tester) async {
    await _mostrarPantalla(tester, servicio);

    expect(find.text('No tienes entregas pendientes'), findsOneWidget);
  });

  testWidgets('completar una entrega la saca de los pendientes',
      (tester) async {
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

  testWidgets('si el servicio no está disponible, lo explica y permite reintentar',
      (tester) async {
    final servicioCaido = ServicioEntregas(_RepositorioSinServicio(), reloj);

    await _mostrarPantalla(tester, servicioCaido);

    expect(find.text(_mensajeSinConexion), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });

  testWidgets('al reintentar con el servicio recuperado, se cargan las entregas',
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
  });

  testWidgets(
      'mientras se completa una entrega, su botón queda deshabilitado y no se '
      'repite la petición', (tester) async {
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
  });

  testWidgets('la tarjeta muestra la importancia de la entrega',
      (tester) async {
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
      'cambiarlas', (tester) async {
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

    await tester.enterText(find.byType(TextField).at(1), 'Leer el capítulo 4');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Baja'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Guardar'));
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardada = (await servicio.pendientes()).single;
    expect(guardada.descripcion, 'Leer el capítulo 4');
    expect(guardada.importancia, Importancia.baja);
  });

  testWidgets('en una entrega sin importancia elegida, el formulario marca Media',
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
  });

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

  testWidgets('al tocar una entrega se abre su detalle con toda la información',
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
  });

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

  testWidgets('eliminar una entrega pide confirmación y la quita de la lista',
      (tester) async {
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

  testWidgets('si se cancela la confirmación, la entrega no se elimina',
      (tester) async {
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

  testWidgets('el botón de tema cambia entre modo oscuro y claro',
      (tester) async {
    final modoTema = ValueNotifier(ThemeMode.dark);

    await _mostrarPantalla(tester, servicio, modoTema: modoTema);
    await tester.tap(find.byTooltip('Cambiar a modo claro'));
    await tester.pumpAndSettle();

    expect(modoTema.value, ThemeMode.light);
    expect(find.byTooltip('Cambiar a modo oscuro'), findsOneWidget);
  });
}
