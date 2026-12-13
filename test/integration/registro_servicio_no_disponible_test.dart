import 'package:flutter_test/flutter_test.dart';
import 'package:recordatorios_entregas/data/repositorio_supabase.dart';
import 'package:recordatorios_entregas/domain/errores.dart';
import 'package:recordatorios_entregas/domain/registro.dart';
import 'package:recordatorios_entregas/domain/reloj.dart';
import 'package:recordatorios_entregas/domain/servicio_entregas.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Escenario de fallo: Supabase no responde. No necesita Supabase real.
///
/// Riesgo que cubre: que el servicio externo falle y no quede rastro útil para
/// diagnosticarlo, o que el registro exponga la dirección del servidor.
void main() {
  test(
    'si Supabase no responde, se registra el error sin datos sensibles',
    () async {
      const direccion = 'http://127.0.0.1:9';
      const clave = 'clave-de-prueba-secreta';
      final registro = RegistroEnMemoria();
      final servicio = ServicioEntregas(
        RepositorioSupabase(
          SupabaseClient(direccion, clave),
          registro: registro,
        ),
        RelojFijo(DateTime(2026, 12, 6, 15, 0)),
        registro: registro,
      );

      await expectLater(
        servicio.pendientes(),
        throwsA(isA<ServicioNoDisponibleException>()),
      );

      expect(
        registro.entradas.any(
          (e) =>
              e.nivel == NivelRegistro.error &&
              e.evento == 'servicio_no_disponible',
        ),
        isTrue,
      );
      expect(registro.texto, isNot(contains('127.0.0.1')));
      expect(registro.texto, isNot(contains(clave)));
    },
  );
}
