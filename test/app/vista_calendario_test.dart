import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/controlador_entregas.dart';
import 'package:recordatorios_entregas/app/vista_calendario.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/filtro_entregas.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

void main() {
  late RelojFijo reloj;
  late ServicioEntregas servicio;
  late ControladorEntregas controlador;
  late String materiaId;
  final abiertas = <Entrega>[];

  // "Ahora" fijo: domingo 6 de diciembre de 2026, 3:00 p. m.
  setUp(() async {
    reloj = RelojFijo(DateTime(2026, 12, 6, 15, 0));
    servicio = ServicioEntregas(RepositorioEnMemoria(), reloj);
    controlador = ControladorEntregas(servicio);
    materiaId = (await servicio.registrarMateria('Cálculo')).id;
    abiertas.clear();
  });

  Future<void> registrar(
    String titulo,
    DateTime fecha, {
    Importancia importancia = Importancia.media,
  }) async {
    await servicio.registrarEntrega(
      materiaId: materiaId,
      titulo: titulo,
      fechaLimite: fecha,
      importancia: importancia,
    );
  }

  Future<void> mostrar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await controlador.cargar();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VistaCalendario(
            controlador: controlador,
            alAbrir: abiertas.add,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  String titulo(WidgetTester tester, String llave) =>
      tester.widget<Text>(find.byKey(Key(llave))).data!;

  testWidgets('empieza en el mes actual con hoy seleccionado', (tester) async {
    await mostrar(tester);

    expect(titulo(tester, 'titulo-mes'), 'Diciembre 2026');
    expect(titulo(tester, 'titulo-dia'), 'domingo, 6 de diciembre');
    expect(find.text('No hay entregas este día'), findsOneWidget);
  });

  testWidgets('los días con entregas llevan marca y al tocarlos se listan', (
    tester,
  ) async {
    await registrar(
      'Taller A',
      DateTime(2026, 12, 8, 10, 0),
      importancia: Importancia.alta,
    );
    await registrar('Taller B', DateTime(2026, 12, 8, 23, 59));
    await registrar('Quiz', DateTime(2026, 12, 20, 9, 0));
    await mostrar(tester);

    expect(find.byKey(const Key('marca-2026-12-08')), findsOneWidget);
    expect(find.byKey(const Key('marca-2026-12-20')), findsOneWidget);
    expect(find.byKey(const Key('marca-2026-12-07')), findsNothing);
    // Aún no se eligió el 8: no se listan.
    expect(find.text('Taller A'), findsNothing);

    await tester.tap(find.byKey(const Key('dia-2026-12-08')));
    await tester.pumpAndSettle();

    expect(titulo(tester, 'titulo-dia'), 'martes, 8 de diciembre');
    expect(find.text('Taller A'), findsOneWidget);
    expect(find.text('Taller B'), findsOneWidget);
    expect(find.text('Quiz'), findsNothing);
  });

  testWidgets('una entrega de las 11:59 p. m. cuenta en su día, no en el '
      'siguiente', (tester) async {
    await registrar('Tarde', DateTime(2026, 12, 8, 23, 59));
    await mostrar(tester);

    expect(find.byKey(const Key('marca-2026-12-08')), findsOneWidget);
    expect(find.byKey(const Key('marca-2026-12-09')), findsNothing);
  });

  testWidgets('hoy también lista lo que vence hoy', (tester) async {
    await registrar('Para hoy', DateTime(2026, 12, 6, 20, 0));
    await mostrar(tester);

    expect(find.text('Para hoy'), findsOneWidget);
  });

  testWidgets('tocar una entrega del día la abre', (tester) async {
    await registrar('Taller A', DateTime(2026, 12, 8, 10, 0));
    await mostrar(tester);
    await tester.tap(find.byKey(const Key('dia-2026-12-08')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Taller A'));
    await tester.pumpAndSettle();

    expect(abiertas.map((e) => e.titulo), ['Taller A']);
  });

  testWidgets('cambia de mes con las flechas, cruza el año y vuelve con Hoy', (
    tester,
  ) async {
    await mostrar(tester);

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pumpAndSettle();
    expect(titulo(tester, 'titulo-mes'), 'Enero 2027');
    expect(titulo(tester, 'titulo-dia'), 'viernes, 1 de enero');

    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mes anterior'));
    await tester.pumpAndSettle();
    expect(titulo(tester, 'titulo-mes'), 'Noviembre 2026');

    await tester.tap(find.byKey(const Key('boton-hoy')));
    await tester.pumpAndSettle();
    expect(titulo(tester, 'titulo-mes'), 'Diciembre 2026');
    expect(titulo(tester, 'titulo-dia'), 'domingo, 6 de diciembre');
  });

  testWidgets('tocar un día del mes vecino lleva a ese mes', (tester) async {
    await mostrar(tester);

    // La cuadrícula de diciembre de 2026 termina el domingo 3 de enero.
    await tester.tap(find.byKey(const Key('dia-2027-01-02')));
    await tester.pumpAndSettle();

    expect(titulo(tester, 'titulo-mes'), 'Enero 2027');
    expect(titulo(tester, 'titulo-dia'), 'sábado, 2 de enero');
  });

  testWidgets('una entrega vencida se ve en su día del pasado', (tester) async {
    await registrar('Antigua', DateTime(2026, 12, 7, 10, 0));
    // El reloj avanza: ahora la entrega ya venció, pero sigue pendiente.
    reloj.avanzarA(DateTime(2026, 12, 10, 9, 0));
    await mostrar(tester);

    expect(find.byKey(const Key('marca-2026-12-07')), findsOneWidget);
    await tester.tap(find.byKey(const Key('dia-2026-12-07')));
    await tester.pumpAndSettle();
    expect(find.text('Antigua'), findsOneWidget);
    expect(find.text('Vencida'), findsOneWidget);
  });

  testWidgets('la búsqueda de la barra también filtra el calendario', (
    tester,
  ) async {
    await registrar('Taller de cálculo', DateTime(2026, 12, 8, 10, 0));
    await registrar('Quiz de física', DateTime(2026, 12, 9, 10, 0));
    await mostrar(tester);
    expect(find.byKey(const Key('marca-2026-12-09')), findsOneWidget);

    controlador.cambiarFiltro(const FiltroEntregas(texto: 'taller'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('marca-2026-12-08')), findsOneWidget);
    expect(find.byKey(const Key('marca-2026-12-09')), findsNothing);
    expect(find.text('Búsqueda: "taller"'), findsOneWidget);
  });
}
