import 'package:flutter/foundation.dart';

import '../domain/registro.dart';

/// Escribe los registros en la consola: en el navegador aparecen en la consola
/// de desarrollo (F12), y con `flutter run` en la terminal.
class RegistroConsola implements Registro {
  const RegistroConsola();

  @override
  void info(String evento, [Map<String, Object?> datos = const {}]) =>
      _escribir(NivelRegistro.info, evento, datos);

  @override
  void advertencia(String evento, [Map<String, Object?> datos = const {}]) =>
      _escribir(NivelRegistro.advertencia, evento, datos);

  @override
  void error(String evento, [Map<String, Object?> datos = const {}]) =>
      _escribir(NivelRegistro.error, evento, datos);

  void _escribir(
    NivelRegistro nivel,
    String evento,
    Map<String, Object?> datos,
  ) {
    final hora = DateTime.now().toUtc().toIso8601String();
    debugPrint('$hora ${EntradaRegistro(nivel, evento, datos).formatear()}');
  }
}
