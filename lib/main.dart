import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/controlador_entregas.dart';
import 'app/pantalla_pendientes.dart';
import 'app/pantalla_sin_configuracion.dart';
import 'app/tema.dart';
import 'data/configuracion.dart';
import 'data/repositorio_supabase.dart';
import 'domain/reloj.dart';
import 'domain/servicio_entregas.dart';

void main() {
  runApp(const AplicacionRecordatorios());
}

class AplicacionRecordatorios extends StatefulWidget {
  const AplicacionRecordatorios({super.key});

  @override
  State<AplicacionRecordatorios> createState() =>
      _EstadoAplicacionRecordatorios();
}

class _EstadoAplicacionRecordatorios extends State<AplicacionRecordatorios> {
  /// Modo oscuro por defecto; la persona puede cambiarlo desde la pantalla.
  final ValueNotifier<ThemeMode> _modoTema = ValueNotifier(ThemeMode.dark);
  ControladorEntregas? _controlador;

  @override
  void initState() {
    super.initState();
    if (ConfiguracionSupabase.estaCompleta) {
      final cliente = SupabaseClient(
        ConfiguracionSupabase.url,
        ConfiguracionSupabase.clave,
      );
      _controlador = ControladorEntregas(
        ServicioEntregas(RepositorioSupabase(cliente), const RelojSistema()),
      );
    }
  }

  @override
  void dispose() {
    _modoTema.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controlador = _controlador;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: _modoTema,
      builder: (context, modo, _) {
        return MaterialApp(
          title: 'Recordatorios de entregas',
          debugShowCheckedModeBanner: false,
          theme: TemaApp.claro(),
          darkTheme: TemaApp.oscuro(),
          themeMode: modo,
          locale: const Locale('es', 'CO'),
          supportedLocales: const [Locale('es', 'CO'), Locale('es')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: controlador == null
              ? const PantallaSinConfiguracion()
              : PantallaPendientes(
                  controlador: controlador,
                  modoTema: _modoTema,
                ),
        );
      },
    );
  }
}
