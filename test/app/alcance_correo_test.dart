import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/controlador_entregas.dart';
import 'package:recordatorios_entregas/app/notificador.dart';
import 'package:recordatorios_entregas/app/pantalla_bloques.dart';
import 'package:recordatorios_entregas/app/pantalla_horario.dart';
import 'package:recordatorios_entregas/app/pantalla_inicio.dart';
import 'package:recordatorios_entregas/data/repositorio_en_memoria.dart';
import 'package:recordatorios_entregas/domain/modelos.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';

/// Notificador de prueba: guarda lo que se le pide mostrar.
class _NotificadorFalso implements Notificador {
  _NotificadorFalso(this._permiso);

  String _permiso;
  final List<String> mostrados = [];

  @override
  bool get disponible => true;

  @override
  String get permiso => _permiso;

  @override
  Future<String> pedirPermiso() async => _permiso = 'granted';

  @override
  void mostrar(String titulo, String cuerpo, String etiqueta) =>
      mostrados.add(titulo);
}

void main() {
  late RelojFijo reloj;
  late ServicioEntregas servicio;
  late String materiaId;

  // Hoy: domingo 6 de diciembre de 2026, 3:00 p. m.
  setUp(() async {
    reloj = RelojFijo(DateTime(2026, 12, 6, 15, 0));
    servicio = ServicioEntregas(RepositorioEnMemoria(), reloj);
    materiaId = (await servicio.registrarMateria('Cálculo')).id;
  });

  Future<ControladorEntregas> mostrarInicio(
    WidgetTester tester, {
    Notificador? notificador,
  }) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final controlador = ControladorEntregas(servicio);
    await tester.pumpWidget(
      MaterialApp(
        home: PantallaInicio(
          controlador: controlador,
          modoTema: ValueNotifier(ThemeMode.dark),
          notificador: notificador,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controlador;
  }

  Future<void> abrirDetalle(WidgetTester tester, String titulo) async {
    await tester.tap(find.textContaining(titulo).first);
    await tester.pumpAndSettle();
  }

  group('formulario y detalle', () {
    testWidgets('el detalle muestra el nivel de recordatorio y las horas', (
      tester,
    ) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 30, 10),
        horasEstimadas: 5,
      );
      await mostrarInicio(tester);
      await abrirDetalle(tester, 'Proyecto');

      expect(
        find.text('Normal: avisa 7, 3 y 1 día y 3 horas antes'),
        findsOneWidget,
      );
      expect(find.text('5 h'), findsOneWidget);
    });

    testWidgets('editar permite elegir nivel y horas estimadas', (
      tester,
    ) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 30, 10),
      );
      await mostrarInicio(tester);
      await abrirDetalle(tester, 'Proyecto');
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const Key('nivel-intensivo')));
      await tester.tap(find.byKey(const Key('nivel-intensivo')));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('sin avisar en horas de descanso'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.byKey(const Key('campo-horas')));
      await tester.enterText(find.byKey(const Key('campo-horas')), '3');
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      final guardada = (await servicio.pendientes()).single;
      expect(guardada.nivelRecordatorio, NivelRecordatorio.intensivo);
      expect(guardada.horasEstimadas, 3);
    });

    testWidgets('sugerir bloques guarda bloques en huecos libres', (
      tester,
    ) async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 8, 12),
        horasEstimadas: 2,
      );
      await mostrarInicio(tester);
      await abrirDetalle(tester, 'Proyecto');
      expect(find.byKey(const Key('sin-bloques')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('boton-sugerir-bloques')),
      );
      await tester.tap(find.byKey(const Key('boton-sugerir-bloques')));
      await tester.pumpAndSettle();

      expect(find.text('Se agregó 1 bloque de estudio'), findsOneWidget);
      expect(find.byKey(const Key('sin-bloques')), findsNothing);
      final bloques = await servicio.listarBloques();
      expect(bloques.single.entregaIds, [entrega.id]);
      expect(bloques.single.duracion, const Duration(hours: 2));
    });

    testWidgets('sin horas estimadas, sugerir explica qué falta', (
      tester,
    ) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 30, 10),
      );
      await mostrarInicio(tester);
      await abrirDetalle(tester, 'Proyecto');

      await tester.ensureVisible(
        find.byKey(const Key('boton-sugerir-bloques')),
      );
      await tester.tap(find.byKey(const Key('boton-sugerir-bloques')));
      await tester.pumpAndSettle();

      expect(
        find.text('Primero indica las horas estimadas de la entrega.'),
        findsOneWidget,
      );
    });

    testWidgets('un bloque guardado se puede quitar', (tester) async {
      final entrega = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 30, 10),
      );
      final bloque = await servicio.registrarBloque(
        entregaIds: [entrega.id],
        inicio: DateTime(2026, 12, 7, 10),
        fin: DateTime(2026, 12, 7, 11),
      );
      await mostrarInicio(tester);
      await abrirDetalle(tester, 'Proyecto');

      final borrar = find.byKey(Key('borrar-bloque-${bloque.id}'));
      await tester.ensureVisible(borrar);
      expect(find.text('7 dic 2026, 10:00 a 11:00'), findsOneWidget);
      await tester.tap(borrar);
      await tester.pumpAndSettle();

      expect(await servicio.listarBloques(), isEmpty);
    });
  });

  group('panel de recordatorios', () {
    testWidgets('muestra la entrega cuando ya toca avisar', (tester) async {
      // Normal: avisa 1 día antes, y la entrega vence mañana a las 10:00.
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10),
      );
      await mostrarInicio(tester);

      expect(find.byKey(const Key('panel-avisos')), findsOneWidget);
      expect(find.text('Taller 1 · Vence en 19 horas'), findsOneWidget);
    });

    testWidgets('no aparece si todavía no toca avisar', (tester) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2027, 2, 1, 10),
      );
      await mostrarInicio(tester);

      expect(find.byKey(const Key('panel-avisos')), findsNothing);
    });

    testWidgets('el nivel suave avisa más tarde que el normal', (tester) async {
      // Vence en 5 días: normal ya avisó (7 d antes); suave aún no (3 d).
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Suave',
        fechaLimite: DateTime(2026, 12, 11, 12),
        nivelRecordatorio: NivelRecordatorio.suave,
      );
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Normal',
        fechaLimite: DateTime(2026, 12, 11, 12),
      );
      await mostrarInicio(tester);

      expect(find.textContaining('Normal ·'), findsOneWidget);
      expect(find.textContaining('Suave ·'), findsNothing);
    });
  });

  group('notificaciones del navegador', () {
    testWidgets('ofrece activarlas y pide permiso al tocar', (tester) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Lejana',
        fechaLimite: DateTime(2027, 2, 1, 10),
      );
      final falso = _NotificadorFalso('default');
      await mostrarInicio(tester, notificador: falso);

      final boton = find.byKey(const Key('boton-activar-notificaciones'));
      expect(boton, findsOneWidget);
      await tester.tap(boton);
      await tester.pumpAndSettle();

      expect(falso.permiso, 'granted');
      expect(boton, findsNothing);
    });

    testWidgets('con permiso, muestra cada aviso una sola vez', (tester) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10),
      );
      final falso = _NotificadorFalso('granted');
      final controlador = await mostrarInicio(tester, notificador: falso);
      expect(falso.mostrados, ['Taller 1']);

      controlador.actualizarAvisos();
      controlador.actualizarAvisos();
      await tester.pump();
      expect(falso.mostrados, ['Taller 1']);

      // Pasa el tiempo y llega otro momento de aviso: se notifica de nuevo.
      reloj.avanzarA(DateTime(2026, 12, 7, 7, 30));
      controlador.actualizarAvisos();
      await tester.pump();
      expect(falso.mostrados, ['Taller 1', 'Taller 1']);
    });

    testWidgets('sin permiso no muestra notificaciones', (tester) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller 1',
        fechaLimite: DateTime(2026, 12, 7, 10),
      );
      final falso = _NotificadorFalso('denied');
      await mostrarInicio(tester, notificador: falso);
      expect(falso.mostrados, isEmpty);
    });
  });

  group('horario de clases', () {
    Future<ControladorEntregas> mostrarHorario(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controlador = ControladorEntregas(servicio);
      await controlador.cargar();
      await tester.pumpWidget(
        MaterialApp(home: PantallaHorario(controlador: controlador)),
      );
      await tester.pumpAndSettle();
      return controlador;
    }

    Future<void> agregarClase(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('boton-agregar-clase')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('clase-materia-$materiaId')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('clase-guardar')));
      await tester.pumpAndSettle();
    }

    testWidgets('sin clases lo explica', (tester) async {
      await mostrarHorario(tester);
      expect(find.byKey(const Key('horario-vacio')), findsOneWidget);
    });

    testWidgets('agrega una clase y la lista por día', (tester) async {
      await mostrarHorario(tester);
      await agregarClase(tester);

      expect(find.text('Lunes'), findsOneWidget);
      expect(find.text('8:00 a 10:00'), findsOneWidget);
      expect((await servicio.listarHorarios()).length, 1);
    });

    testWidgets('rechaza una clase que se cruza con otra', (tester) async {
      await mostrarHorario(tester);
      await agregarClase(tester);
      await agregarClase(tester);

      expect(find.byKey(const Key('clase-error')), findsOneWidget);
      expect(
        find.textContaining('se cruza con otra clase de 8:00 a 10:00'),
        findsOneWidget,
      );
      expect((await servicio.listarHorarios()).length, 1);
    });

    testWidgets('se puede quitar una clase', (tester) async {
      await mostrarHorario(tester);
      await agregarClase(tester);
      final clase = (await servicio.listarHorarios()).single;

      await tester.tap(find.byKey(Key('borrar-clase-${clase.id}')));
      await tester.pumpAndSettle();

      expect(await servicio.listarHorarios(), isEmpty);
    });

    testWidgets('se abre desde la barra lateral', (tester) async {
      await mostrarInicio(tester);
      await tester.tap(find.byTooltip('Abrir menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav-horario')));
      await tester.pumpAndSettle();

      expect(find.text('Horario de clases'), findsWidgets);
      expect(find.byKey(const Key('boton-agregar-clase')), findsOneWidget);
    });
  });

  group('pantalla de bloques', () {
    testWidgets('lista los bloques con los títulos de sus entregas', (
      tester,
    ) async {
      final a = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 30, 10),
      );
      final b = await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller',
        fechaLimite: DateTime(2026, 12, 30, 12),
      );
      final bloque = await servicio.registrarBloque(
        entregaIds: [a.id, b.id],
        inicio: DateTime(2026, 12, 7, 10),
        fin: DateTime(2026, 12, 7, 12),
      );
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controlador = ControladorEntregas(servicio);
      await tester.pumpWidget(
        MaterialApp(home: PantallaBloques(controlador: controlador)),
      );
      await controlador.cargar();
      await tester.pumpAndSettle();

      expect(find.byKey(Key('bloque-${bloque.id}')), findsOneWidget);
      expect(find.text('Proyecto, Taller'), findsOneWidget);

      await tester.tap(find.byKey(Key('borrar-bloque-${bloque.id}')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('bloques-vacio')), findsOneWidget);
    });

    testWidgets('generar bloques con varias entregas los comparte', (
      tester,
    ) async {
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Proyecto',
        fechaLimite: DateTime(2026, 12, 9, 12),
        horasEstimadas: 2,
      );
      await servicio.registrarEntrega(
        materiaId: materiaId,
        titulo: 'Taller',
        fechaLimite: DateTime(2026, 12, 9, 18),
        horasEstimadas: 2,
      );
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final controlador = ControladorEntregas(servicio);
      await tester.pumpWidget(
        MaterialApp(home: PantallaBloques(controlador: controlador)),
      );
      await controlador.cargar();
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('boton-generar-bloques')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Proyecto'));
      await tester.tap(find.text('Taller'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('generar-guardar')));
      await tester.pumpAndSettle();

      final bloques = await servicio.listarBloques();
      expect(bloques, isNotEmpty);
      expect(bloques.every((b) => b.entregaIds.length == 2), isTrue);
    });
  });
}
