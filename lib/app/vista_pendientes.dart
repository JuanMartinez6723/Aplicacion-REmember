import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import '../domain/recordatorios.dart';
import 'componentes.dart';
import 'controlador_entregas.dart';
import 'notificador.dart';

/// Contenido de la pantalla principal: saludo de bienvenida y las entregas
/// pendientes, de la fecha límite más cercana a la más lejana. Respeta la
/// búsqueda y los filtros de la barra lateral.
class VistaPendientes extends StatelessWidget {
  const VistaPendientes({
    super.key,
    required this.controlador,
    required this.alAbrir,
    this.notificador,
  });

  /// Para ofrecer activar las notificaciones del navegador.
  final Notificador? notificador;

  final ControladorEntregas controlador;
  final void Function(Entrega entrega) alAbrir;

  @override
  Widget build(BuildContext context) {
    final c = controlador;
    if (c.errorDeCarga != null) {
      return EstadoMensaje(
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
      return const EstadoMensaje(
        icono: Icons.task_alt_outlined,
        titulo: 'No tienes entregas pendientes',
        detalle: 'Cuando registres una entrega aparecerá aquí, ordenada por fecha límite.',
      );
    }
    final lista = c.pendientesFiltradas;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: RefreshIndicator(
          onRefresh: c.cargar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              const _Bienvenida(),
              if (c.avisos.isNotEmpty)
                _PanelAvisos(
                  controlador: c,
                  alAbrir: alAbrir,
                  notificador: notificador,
                )
              else if (notificador != null)
                _ActivarNotificaciones(notificador: notificador!),
              if (c.filtro.hayFiltros())
                FiltrosActivos(
                  controlador: c,
                  conPeriodo: true,
                  mostradas: lista.length,
                  total: c.pendientes.length,
                ),
              if (lista.isEmpty)
                const _SinResultados()
              else
                for (final entrega in lista) ...[
                  TarjetaEntrega(
                    entrega: entrega,
                    materia: c.nombreMateria(entrega.materiaId),
                    etiqueta: c.etiquetaPlazo(entrega),
                    alAbrir: () => alAbrir(entrega),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Bienvenida extends StatelessWidget {
  const _Bienvenida();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '¡Hola! Bienvenido a tus entregas',
            style: tema.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Estas son tus tareas más cercanas',
            style: tema.textTheme.bodyLarge?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SinResultados extends StatelessWidget {
  const _SinResultados();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 24),
      child: EstadoMensaje(
        icono: Icons.search_off_outlined,
        titulo: 'Ninguna entrega coincide',
        detalle: 'Prueba con otra búsqueda o quita algún filtro.',
      ),
    );
  }
}

/// Entregas que ya tienen un aviso vigente según su nivel de recordatorio.
class _PanelAvisos extends StatelessWidget {
  const _PanelAvisos({
    required this.controlador,
    required this.alAbrir,
    required this.notificador,
  });

  final ControladorEntregas controlador;
  final void Function(Entrega entrega) alAbrir;
  final Notificador? notificador;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final avisos = controlador.avisos;
    return Container(
      key: const Key('panel-avisos'),
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: esquema.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: esquema.primary.withValues(alpha: 0.35)),
      ),
      // Material transparente: el ListTile pinta su fondo en el Material más
      // cercano y el fondo de este recuadro lo taparía.
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 20,
                  color: esquema.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Recordatorios',
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: esquema.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            for (final entrega in avisos)
              ListTile(
                key: Key('aviso-${entrega.id}'),
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${entrega.titulo} · '
                  '${textoDeAviso(entrega, controlador.ahora)}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => alAbrir(entrega),
              ),
            if (notificador != null)
              _ActivarNotificaciones(notificador: notificador!),
          ],
        ),
      ),
    );
  }
}

/// Botón para activar las notificaciones del navegador (solo web y mientras
/// la persona no haya dado ni negado el permiso).
class _ActivarNotificaciones extends StatefulWidget {
  const _ActivarNotificaciones({required this.notificador});

  final Notificador notificador;

  @override
  State<_ActivarNotificaciones> createState() => _EstadoActivarNotificaciones();
}

class _EstadoActivarNotificaciones extends State<_ActivarNotificaciones> {
  @override
  Widget build(BuildContext context) {
    final n = widget.notificador;
    if (!n.disponible || n.permiso != 'default') return const SizedBox.shrink();
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('boton-activar-notificaciones'),
        onPressed: () async {
          await n.pedirPermiso();
          if (mounted) setState(() {});
        },
        icon: const Icon(Icons.notifications_none),
        label: const Text('Activar avisos del navegador'),
      ),
    );
  }
}
