import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'controlador_entregas.dart';
import 'formato.dart';
import 'formulario_entrega.dart';
import 'tema.dart';

/// Pantalla principal: entregas pendientes, de la fecha límite más cercana a
/// la más lejana.
class PantallaPendientes extends StatefulWidget {
  const PantallaPendientes({
    super.key,
    required this.controlador,
    required this.modoTema,
  });

  final ControladorEntregas controlador;
  final ValueNotifier<ThemeMode> modoTema;

  @override
  State<PantallaPendientes> createState() => _EstadoPantallaPendientes();
}

class _EstadoPantallaPendientes extends State<PantallaPendientes> {
  @override
  void initState() {
    super.initState();
    widget.controlador.cargar();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return ListenableBuilder(
      listenable: widget.controlador,
      builder: (context, _) {
        final c = widget.controlador;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: tema.scaffoldBackgroundColor,
            scrolledUnderElevation: 0,
            centerTitle: false,
            toolbarHeight: 72,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mis entregas',
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _resumen(c),
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: esquema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              _BotonTema(modoTema: widget.modoTema),
              const SizedBox(width: 12),
            ],
          ),
          body: _cuerpo(context, c),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: esquema.primary,
            foregroundColor: esquema.onPrimary,
            onPressed: () => _abrirFormulario(),
            icon: const Icon(Icons.add),
            label: const Text('Nueva entrega'),
          ),
        );
      },
    );
  }

  String _resumen(ControladorEntregas c) {
    if (c.errorDeCarga != null) return 'No se pudo cargar';
    if (c.cargando && c.pendientes.isEmpty) return 'Cargando…';
    if (c.pendientes.isEmpty) return 'Sin pendientes';
    if (c.pendientes.length == 1) return '1 pendiente';
    return '${c.pendientes.length} pendientes';
  }

  Widget _cuerpo(BuildContext context, ControladorEntregas c) {
    if (c.errorDeCarga != null) {
      return _EstadoMensaje(
        icono: Icons.cloud_off_outlined,
        titulo: c.errorDeCarga!,
        accion: FilledButton.tonal(
          onPressed: c.cargar,
          child: const Text('Reintentar'),
        ),
      );
    }
    if (c.cargando && c.pendientes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (c.pendientes.isEmpty) {
      return const _EstadoMensaje(
        icono: Icons.task_alt_outlined,
        titulo: 'No tienes entregas pendientes',
        detalle:
            'Cuando registres una entrega aparecerá aquí, ordenada por fecha límite.',
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: RefreshIndicator(
          onRefresh: c.cargar,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: c.pendientes.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, indice) {
              final entrega = c.pendientes[indice];
              return _TarjetaEntrega(
                entrega: entrega,
                materia: c.nombreMateria(entrega.materiaId),
                etiqueta: c.etiquetaPlazo(entrega),
                alEditar: () => _abrirFormulario(entrega: entrega),
                completando: c.estaCompletando(entrega.id),
                alCompletar: () => _completar(entrega),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _abrirFormulario({Entrega? entrega}) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormularioEntrega(
          controlador: widget.controlador,
          entrega: entrega,
        ),
      ),
    );
    if (guardado == true && mounted) {
      _mostrarAviso(entrega == null ? 'Entrega registrada' : 'Cambios guardados');
    }
  }

  Future<void> _completar(Entrega entrega) async {
    if (widget.controlador.estaCompletando(entrega.id)) return;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contextoDialogo) => AlertDialog(
        title: const Text('¿Marcar como completada?'),
        content: Text(
          '"${entrega.titulo}" saldrá de tus pendientes y ya no podrás editarla.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(contextoDialogo).pop(true),
            child: const Text('Sí, completar'),
          ),
        ],
      ),
    );
    if (confirmado != true) return;
    final error = await widget.controlador.completarEntrega(entrega.id);
    if (!mounted) return;
    _mostrarAviso(error ?? 'Entrega completada');
  }

  void _mostrarAviso(String texto) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(texto)));
  }
}

class _BotonTema extends StatelessWidget {
  const _BotonTema({required this.modoTema});

  final ValueNotifier<ThemeMode> modoTema;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: modoTema,
      builder: (context, modo, _) {
        final oscuro = modo != ThemeMode.light;
        return IconButton(
          tooltip: oscuro ? 'Cambiar a modo claro' : 'Cambiar a modo oscuro',
          style: IconButton.styleFrom(
            side: BorderSide(color: esquema.outlineVariant),
          ),
          icon: Icon(
            oscuro ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
          ),
          onPressed: () {
            modoTema.value = oscuro ? ThemeMode.light : ThemeMode.dark;
          },
        );
      },
    );
  }
}

class _TarjetaEntrega extends StatelessWidget {
  const _TarjetaEntrega({
    required this.entrega,
    required this.materia,
    required this.etiqueta,
    required this.alEditar,
    required this.alCompletar,
    required this.completando,
  });

  final Entrega entrega;
  final String materia;
  final String etiqueta;
  final VoidCallback alEditar;
  final VoidCallback alCompletar;
  final bool completando;

  Color _colorImportancia(ColorScheme esquema) {
    switch (entrega.importancia) {
      case Importancia.alta:
        return esquema.error;
      case Importancia.media:
        return esquema.primary;
      case Importancia.baja:
        return esquema.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final colores = coloresDePlazo(etiqueta, tema.brightness);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: esquema.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: esquema.outlineVariant),
      ),
      child: InkWell(
        onTap: alEditar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entrega.titulo,
                      style: tema.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      materia,
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: esquema.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colores.fondo,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            etiqueta,
                            style: tema.textTheme.labelMedium?.copyWith(
                              color: colores.texto,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          formatearFechaHora(entrega.fechaLimite),
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: esquema.onSurfaceVariant,
                          ),
                        ),
                        Tooltip(
                          message: 'Importancia ${entrega.importancia.etiqueta}',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.flag_outlined,
                                size: 16,
                                color: _colorImportancia(esquema),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                entrega.importancia.etiqueta,
                                style: tema.textTheme.bodySmall?.copyWith(
                                  color: _colorImportancia(esquema),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Marcar como completada',
                icon: completando
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check_circle_outline),
                color: esquema.onSurfaceVariant,
                onPressed: completando ? null : alCompletar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EstadoMensaje extends StatelessWidget {
  const _EstadoMensaje({
    required this.icono,
    required this.titulo,
    this.detalle,
    this.accion,
  });

  final IconData icono;
  final String titulo;
  final String? detalle;
  final Widget? accion;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icono, size: 48, color: esquema.onSurfaceVariant),
              const SizedBox(height: 16),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: tema.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (detalle != null) ...[
                const SizedBox(height: 8),
                Text(
                  detalle!,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: esquema.onSurfaceVariant,
                  ),
                ),
              ],
              if (accion != null) ...[
                const SizedBox(height: 20),
                accion!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
