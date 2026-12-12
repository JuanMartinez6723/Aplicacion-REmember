/// Registros (logs) de la aplicación.
///
/// Regla de oro: un registro dice QUÉ pasó, nunca CON QUÉ DATOS. Se registran
/// identificadores, códigos de regla y tipos de error. No se registran títulos
/// de entregas, nombres de materias, claves, direcciones del servidor ni
/// mensajes de excepciones técnicas, que pueden contener esos datos.
abstract class Registro {
  void info(String evento, [Map<String, Object?> datos = const {}]);

  void advertencia(String evento, [Map<String, Object?> datos = const {}]);

  void error(String evento, [Map<String, Object?> datos = const {}]);
}

/// No registra nada. Es el valor por defecto, para que las pruebas y el
/// código que no necesita registros no tengan que configurarlo.
class RegistroSilencioso implements Registro {
  const RegistroSilencioso();

  @override
  void info(String evento, [Map<String, Object?> datos = const {}]) {}

  @override
  void advertencia(String evento, [Map<String, Object?> datos = const {}]) {}

  @override
  void error(String evento, [Map<String, Object?> datos = const {}]) {}
}

enum NivelRegistro { info, advertencia, error }

class EntradaRegistro {
  final NivelRegistro nivel;
  final String evento;
  final Map<String, Object?> datos;

  const EntradaRegistro(this.nivel, this.evento, this.datos);

  /// Una sola línea, fácil de buscar: `ADVERTENCIA regla_rechazada regla=R1`.
  String formatear() {
    final nombreNivel = switch (nivel) {
      NivelRegistro.info => 'INFO',
      NivelRegistro.advertencia => 'ADVERTENCIA',
      NivelRegistro.error => 'ERROR',
    };
    final pares = datos.entries.map((e) => '${e.key}=${e.value}').join(' ');
    return pares.isEmpty
        ? '$nombreNivel $evento'
        : '$nombreNivel $evento $pares';
  }

  @override
  String toString() => formatear();
}

/// Guarda las entradas en una lista. Se usa en las pruebas para comprobar qué
/// se registró y, sobre todo, qué NO se registró.
class RegistroEnMemoria implements Registro {
  final List<EntradaRegistro> entradas = [];

  @override
  void info(String evento, [Map<String, Object?> datos = const {}]) {
    entradas.add(EntradaRegistro(NivelRegistro.info, evento, datos));
  }

  @override
  void advertencia(String evento, [Map<String, Object?> datos = const {}]) {
    entradas.add(EntradaRegistro(NivelRegistro.advertencia, evento, datos));
  }

  @override
  void error(String evento, [Map<String, Object?> datos = const {}]) {
    entradas.add(EntradaRegistro(NivelRegistro.error, evento, datos));
  }

  /// Todo lo registrado, en un solo texto, para buscar datos que no deberían
  /// estar ahí.
  String get texto => entradas.map((e) => e.formatear()).join('\n');
}
