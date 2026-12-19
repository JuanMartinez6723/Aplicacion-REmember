import 'dart:async';

import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import '../domain/recordatorios.dart';
import 'barra_lateral.dart';
import 'componentes.dart';
import 'controlador_entregas.dart';
import 'formulario_entrega.dart';
import 'pantalla_ayuda.dart';
import 'notificador.dart';
import 'pantalla_detalle_entrega.dart';
import 'pantalla_bloques.dart';
import 'pantalla_horario.dart';
import 'pantalla_materias.dart';
import 'vista_calendario.dart';
import 'vista_completadas.dart';
import 'vista_pendientes.dart';

/// Pantalla principal: barra superior, barra lateral y la sección elegida
/// (pendientes o completadas).
///
/// La barra lateral se despliega y se recoge con el botón de menú. En pantallas
/// anchas (web) empieza abierta y empuja el contenido; en pantallas angostas
/// (celular) empieza cerrada y se abre sobre el contenido.
class PantallaInicio extends StatefulWidget {
  const PantallaInicio({
    super.key,
    required this.controlador,
    required this.modoTema,
    this.notificador,
    this.intervaloAvisos = const Duration(minutes: 1),
  });

  final ControladorEntregas controlador;
  final ValueNotifier<ThemeMode> modoTema;

  /// Avisos del navegador. Si es null se usa el de la plataforma.
  final Notificador? notificador;

  /// Cada cuánto se revisa si toca mostrar un aviso nuevo.
  final Duration intervaloAvisos;

  @override
  State<PantallaInicio> createState() => _EstadoPantallaInicio();
}

class _EstadoPantallaInicio extends State<PantallaInicio> {
  /// Desde este ancho (en píxeles lógicos) la barra lateral queda fija.
  static const double _anchoBarraFija = 900;
  static const double _anchoBarra = 300;

  VistaInicio _vista = VistaInicio.pendientes;
  bool _barraAbierta = false;
  bool? _ultimaFija;
  late final Notificador _notificador;
  Timer? _temporizador;

  /// Avisos que ya se mostraron como notificación del navegador (entrega y
  /// momento), para no repetirlos.
  final Set<String> _notificados = {};

  @override
  void initState() {
    super.initState();
    _notificador = widget.notificador ?? crearNotificador();
    widget.controlador.cargar();
    widget.controlador.addListener(_notificarAvisos);
    _temporizador = Timer.periodic(widget.intervaloAvisos, (_) {
      widget.controlador.actualizarAvisos();
    });
  }

  @override
  void dispose() {
    _temporizador?.cancel();
    widget.controlador.removeListener(_notificarAvisos);
    super.dispose();
  }

  /// Muestra una notificación del navegador por cada aviso nuevo (si la
  /// persona dio permiso). Dentro de la aplicación el aviso siempre se ve en
  /// el panel de recordatorios.
  void _notificarAvisos() {
    if (!_notificador.disponible || _notificador.permiso != 'granted') return;
    final c = widget.controlador;
    for (final entrega in c.avisos) {
      final momento = avisoVigente(entrega, c.ahora);
      if (momento == null) continue;
      final clave = '${entrega.id}|${momento.toIso8601String()}';
      if (_notificados.add(clave)) {
        _notificador.mostrar(
          entrega.titulo,
          '${c.nombreMateria(entrega.materiaId)}: '
          '${textoDeAviso(entrega, c.ahora)}',
          clave,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return LayoutBuilder(
      builder: (context, caja) {
        final fija = caja.maxWidth >= _anchoBarraFija;
        // Al cruzar el ancho límite la barra vuelve a su estado inicial.
        if (_ultimaFija != fija) {
          _ultimaFija = fija;
          _barraAbierta = fija;
        }
        final barra = BarraLateral(
          controlador: widget.controlador,
          modoTema: widget.modoTema,
          vista: _vista,
          alElegirVista: (vista) => _elegirVista(vista, fija),
          alAbrirMaterias: () => _abrirPantalla(
            fija,
            PantallaMaterias(controlador: widget.controlador),
          ),
          alAbrirHorario: () => _abrirPantalla(
            fija,
            PantallaHorario(controlador: widget.controlador),
          ),
          alAbrirBloques: () => _abrirPantalla(
            fija,
            PantallaBloques(controlador: widget.controlador),
          ),
          alAbrirAyuda: () => _abrirPantalla(fija, const PantallaAyuda()),
        );
        return ListenableBuilder(
          listenable: widget.controlador,
          builder: (context, _) {
            final c = widget.controlador;
            final enPendientes = _vista == VistaInicio.pendientes;
            // Botón "atrás" del celular: primero cierra el menú abierto sobre
            // la lista y luego vuelve a Pendientes; solo desde Pendientes con
            // el menú cerrado sale de la aplicación.
            final menuSobrepuesto = _barraAbierta && !fija;
            return PopScope(
              canPop: !menuSobrepuesto && _vista == VistaInicio.pendientes,
              onPopInvokedWithResult: (salio, _) {
                if (salio) return;
                setState(() {
                  if (menuSobrepuesto) {
                    _barraAbierta = false;
                  } else {
                    _vista = VistaInicio.pendientes;
                  }
                });
              },
              child: Scaffold(
                appBar: AppBar(
                  backgroundColor: tema.scaffoldBackgroundColor,
                  scrolledUnderElevation: 0,
                  centerTitle: false,
                  toolbarHeight: 72,
                  automaticallyImplyLeading: false,
                  leading: IconButton(
                    key: const Key('boton-menu'),
                    tooltip: _barraAbierta ? 'Cerrar menú' : 'Abrir menú',
                    onPressed: () =>
                        setState(() => _barraAbierta = !_barraAbierta),
                    icon: Badge(
                      isLabelVisible:
                          !_barraAbierta &&
                          c.filtro.hayFiltros(conPeriodo: enPendientes),
                      label: Text(
                        '${c.filtro.cantidadActivos(conPeriodo: enPendientes)}',
                      ),
                      child: Icon(_barraAbierta ? Icons.menu_open : Icons.menu),
                    ),
                  ),
                  // Logo a la izquierda y, junto a él, la sección que se está
                  // viendo. En pantallas angostas el logo se reduce al ícono.
                  title: Row(
                    children: [
                      LogoRemember(compacto: caja.maxWidth < 600),
                      const SizedBox(width: 14),
                      Container(
                        width: 1,
                        height: 30,
                        color: esquema.outlineVariant,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _tituloVista(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _subtituloVista(c),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.bodySmall?.copyWith(
                                color: esquema.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                body: fija
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AnimatedSize(
                            duration: const Duration(milliseconds: 200),
                            alignment: Alignment.centerLeft,
                            child: _barraAbierta
                                ? Row(
                                    children: [
                                      SizedBox(
                                        width: _anchoBarra,
                                        child: barra,
                                      ),
                                      VerticalDivider(
                                        width: 1,
                                        color: esquema.outlineVariant,
                                      ),
                                    ],
                                  )
                                : const SizedBox.shrink(),
                          ),
                          Expanded(child: _contenido(c)),
                        ],
                      )
                    : Stack(
                        children: [
                          Positioned.fill(child: _contenido(c)),
                          if (_barraAbierta) ..._panelSobrepuesto(barra, caja),
                        ],
                      ),
                floatingActionButton: _vista != VistaInicio.completadas
                    ? FloatingActionButton.extended(
                        backgroundColor: esquema.primary,
                        foregroundColor: esquema.onPrimary,
                        onPressed: _abrirFormulario,
                        icon: const Icon(Icons.add),
                        label: const Text('Nueva entrega'),
                      )
                    : null,
              ),
            );
          },
        );
      },
    );
  }

  /// En pantallas angostas: fondo oscuro que cierra la barra al tocarlo y el
  /// panel que entra deslizándose desde la izquierda.
  List<Widget> _panelSobrepuesto(Widget barra, BoxConstraints caja) {
    final ancho = caja.maxWidth * 0.85 < _anchoBarra
        ? caja.maxWidth * 0.85
        : _anchoBarra;
    return [
      Positioned.fill(
        child: GestureDetector(
          key: const Key('fondo-barra'),
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _barraAbierta = false),
          child: const ColoredBox(color: Color(0x73000000)),
        ),
      ),
      Positioned(
        left: 0,
        top: 0,
        bottom: 0,
        width: ancho,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: -1, end: 0),
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          builder: (context, t, hijo) =>
              FractionalTranslation(translation: Offset(t, 0), child: hijo),
          child: Material(
            elevation: 8,
            color: Theme.of(context).colorScheme.surface,
            child: barra,
          ),
        ),
      ),
    ];
  }

  Widget _contenido(ControladorEntregas c) {
    return switch (_vista) {
      VistaInicio.pendientes => VistaPendientes(
        controlador: c,
        alAbrir: _abrirDetalle,
        notificador: _notificador,
      ),
      VistaInicio.calendario => VistaCalendario(
        controlador: c,
        alAbrir: _abrirDetalle,
      ),
      VistaInicio.completadas => VistaCompletadas(controlador: c),
    };
  }

  void _elegirVista(VistaInicio vista, bool barraFija) {
    setState(() {
      _vista = vista;
      // En el celular la barra se cierra al navegar; en pantallas anchas sigue
      // abierta hasta que la persona la recoja.
      if (!barraFija) _barraAbierta = false;
    });
  }

  /// Abre una pantalla aparte (materias, ayuda). En el celular, el panel se
  /// cierra para que al volver se vea la lista.
  void _abrirPantalla(bool barraFija, Widget pantalla) {
    if (!barraFija) setState(() => _barraAbierta = false);
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => pantalla));
  }

  String _tituloVista() => switch (_vista) {
    VistaInicio.pendientes => 'Mis entregas',
    VistaInicio.calendario => 'Calendario',
    VistaInicio.completadas => 'Completadas',
  };

  String _subtituloVista(ControladorEntregas c) => switch (_vista) {
    VistaInicio.pendientes => _resumenPendientes(c),
    VistaInicio.calendario => 'Fechas límite por día',
    VistaInicio.completadas => _resumenCompletadas(c),
  };

  String _resumenPendientes(ControladorEntregas c) {
    if (c.errorDeCarga != null) return 'No se pudo cargar';
    if (c.cargando && c.pendientes.isEmpty) return 'Cargando…';
    if (c.pendientes.isEmpty) return 'Sin pendientes';
    if (c.pendientes.length == 1) return '1 pendiente';
    return '${c.pendientes.length} pendientes';
  }

  String _resumenCompletadas(ControladorEntregas c) {
    if (c.errorDeCarga != null) return 'No se pudo cargar';
    if (c.cargando && c.completadas.isEmpty) return 'Cargando…';
    if (c.completadas.isEmpty) return 'Ninguna en los últimos 7 días';
    if (c.completadas.length == 1) return '1 en los últimos 7 días';
    return '${c.completadas.length} en los últimos 7 días';
  }

  Future<void> _abrirFormulario() async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormularioEntrega(controlador: widget.controlador),
      ),
    );
    if (guardado == true && mounted) {
      _mostrarAviso('Entrega registrada');
    }
  }

  /// Abre el detalle de la entrega. Si allí se completa o se elimina, la
  /// pantalla de detalle se cierra y devuelve el aviso que se debe mostrar.
  Future<void> _abrirDetalle(Entrega entrega) async {
    final aviso = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => PantallaDetalleEntrega(
          controlador: widget.controlador,
          entregaId: entrega.id,
        ),
      ),
    );
    if (aviso != null && mounted) _mostrarAviso(aviso);
  }

  void _mostrarAviso(String texto) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(texto)));
  }
}
