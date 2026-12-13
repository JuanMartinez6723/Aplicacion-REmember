import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/app/informacion_app.dart';
import 'package:recordatorios_entregas/app/pantalla_ayuda.dart';

void main() {
  Future<void> mostrar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PantallaAyuda()));
    await tester.pumpAndSettle();
  }

  testWidgets('muestra el nombre, la versión, el autor y el repositorio', (
    tester,
  ) async {
    await mostrar(tester);

    expect(find.text(nombreApp), findsOneWidget);
    expect(find.text(descripcionApp), findsOneWidget);
    expect(find.text('Versión $versionApp'), findsOneWidget);
    expect(find.text(autorApp), findsOneWidget);
    expect(find.text(urlRepositorio), findsOneWidget);
  });

  testWidgets('explica cómo usarla y las seis reglas', (tester) async {
    await mostrar(tester);

    expect(find.text('Cómo usarla'), findsOneWidget);
    expect(find.text('Busca y filtra'), findsOneWidget);
    expect(find.text('Reglas que aplica'), findsOneWidget);
    for (final regla in ['R1', 'R2', 'R3', 'R4', 'R5', 'R6']) {
      expect(find.text(regla), findsOneWidget);
    }
  });

  testWidgets('copiar el enlace lo deja en el portapapeles', (tester) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (llamada) async {
        if (llamada.method == 'Clipboard.setData') {
          copiado = (llamada.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await mostrar(tester);

    await tester.tap(find.byKey(const Key('copiar-enlace')));
    await tester.pumpAndSettle();

    expect(copiado, urlRepositorio);
    expect(find.text('Enlace copiado'), findsOneWidget);
  });

  test('la versión mostrada coincide con la de pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final coincidencia = RegExp(
      r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)',
      multiLine: true,
    ).firstMatch(pubspec);

    expect(coincidencia, isNotNull);
    expect(coincidencia!.group(1), versionApp);
  });
}
