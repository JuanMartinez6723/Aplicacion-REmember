import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/controlador_entregas.dart';
import 'package:recordatorios_entregas/app/pantalla_materias.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

void main() {
  late ServicioEntregas servicio;

  // "Ahora" fijo: 6 de diciembre de 2026, 3:00 p. m.
  setUp(() {
    servicio = ServicioEntregas(
      RepositorioEnMemoria(),
      RelojFijo(DateTime(2026, 12, 6, 15, 0)),
    );
  });

  Future<void> mostrar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final controlador = ControladorEntregas(servicio);
    await controlador.cargar();
    await tester.pumpWidget(
      MaterialApp(home: PantallaMaterias(controlador: controlador)),
    );
    await tester.pumpAndSettle();
  }

  Future<Materia> conPendiente(String nombre) async {
    final materia = await servicio.registrarMateria(nombre);
    await servicio.registrarEntrega(
      materiaId: materia.id,
      titulo: 'Taller',
      fechaLimite: DateTime(2026, 12, 8, 10, 0),
    );
    return materia;
  }

  testWidgets('sin materias lo explica', (tester) async {
    await mostrar(tester);

    expect(find.text('Aún no tienes materias'), findsOneWidget);
  });

  testWidgets('lista las materias con su número de pendientes', (tester) async {
    await conPendiente('Cálculo');
    await servicio.registrarMateria('Física');

    await mostrar(tester);

    expect(find.text('Cálculo'), findsOneWidget);
    expect(find.text('1 entrega pendiente'), findsOneWidget);
    expect(find.text('Física'), findsOneWidget);
    expect(find.text('Sin entregas pendientes'), findsOneWidget);
  });

  testWidgets('crea una materia nueva', (tester) async {
    await mostrar(tester);

    await tester.tap(find.byKey(const Key('boton-nueva-materia')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Álgebra');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Álgebra'), findsOneWidget);
    expect(find.text('Materia creada'), findsOneWidget);
  });

  testWidgets('renombra una materia', (tester) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await mostrar(tester);

    await tester.tap(find.byKey(Key('renombrar-${materia.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo-nombre-materia')),
      'Cálculo diferencial',
    );
    await tester.tap(find.byKey(const Key('guardar-nombre-materia')));
    await tester.pumpAndSettle();

    expect(find.text('Cálculo diferencial'), findsOneWidget);
    expect(find.text('Materia renombrada'), findsOneWidget);
  });

  testWidgets('renombrar con el nombre de otra materia muestra el error', (
    tester,
  ) async {
    final calculo = await servicio.registrarMateria('Cálculo');
    await servicio.registrarMateria('Física');
    await mostrar(tester);

    await tester.tap(find.byKey(Key('renombrar-${calculo.id}')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('campo-nombre-materia')),
      'física',
    );
    await tester.tap(find.byKey(const Key('guardar-nombre-materia')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Ya existe una materia'), findsOneWidget);
    // El diálogo sigue abierto para corregir el nombre.
    expect(find.byKey(const Key('campo-nombre-materia')), findsOneWidget);
  });

  testWidgets('R5: una materia con pendientes no se elimina y se explica', (
    tester,
  ) async {
    final materia = await conPendiente('Cálculo');
    await mostrar(tester);

    await tester.tap(find.byKey(Key('eliminar-materia-${materia.id}')));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar esta materia?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmar-eliminar-materia')));
    await tester.pumpAndSettle();

    expect(find.textContaining('tiene 1 entrega pendiente'), findsOneWidget);
    expect(find.text('Cálculo'), findsOneWidget);
  });

  testWidgets('elimina una materia sin pendientes tras confirmar', (
    tester,
  ) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await mostrar(tester);

    await tester.tap(find.byKey(Key('eliminar-materia-${materia.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmar-eliminar-materia')));
    await tester.pumpAndSettle();

    expect(find.text('Materia eliminada'), findsOneWidget);
    expect(find.text('Aún no tienes materias'), findsOneWidget);
  });

  testWidgets('cancelar la confirmación no elimina nada', (tester) async {
    final materia = await servicio.registrarMateria('Cálculo');
    await mostrar(tester);

    await tester.tap(find.byKey(Key('eliminar-materia-${materia.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('Cálculo'), findsOneWidget);
  });
}
