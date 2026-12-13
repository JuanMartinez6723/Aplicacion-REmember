import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'componentes.dart';
import 'controlador_entregas.dart';

/// Contenido de la pantalla principal: saludo de bienvenida y las entregas
/// pendientes, de la fecha límite más cercana a la más lejana. Respeta la
/// búsqueda y los filtros de la barra lateral.
class VistaPendientes extends StatelessWidget {
  const VistaPendientes({
    super.key,
    required this.controlador,
    required this.alAbrir,
  });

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
        detalle:
            'Cuando registres una entrega aparecerá aquí, ordenada por fecha límite.',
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
