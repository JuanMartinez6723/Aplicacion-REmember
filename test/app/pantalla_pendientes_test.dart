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

    await tester.tap(find.byTooltip('Marcar como completada'));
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

    repositorio.pausa = Completer<void>();
    await tester.tap(find.byTooltip('Marcar como completada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí, completar'));
    // La petición arrancó y sigue en espera.
    await tester.pump(const Duration(milliseconds: 500));

    final boton = tester.widget<IconButton>(
      find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == 'Marcar como completada',
      ),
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

    await tester.tap(find.text('Taller 1'));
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

    await tester.tap(find.text('Taller 1'));
    await tester.pumpAndSettle();

    final media = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'Media'),
    );
    expect(media.selected, isTrue);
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
