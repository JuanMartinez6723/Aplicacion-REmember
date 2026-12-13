import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'componentes.dart';
import 'controlador_entregas.dart';
import 'formato.dart';
import 'tema.dart';

/// Registro temporal de lo que la persona completó en los últimos 7 días.
/// Cada tarjeta se despliega al tocarla para ver toda la información de la
/// entrega. No tienen acciones: una entrega completada no se edita ni se
/// elimina (R3 y R4).
class VistaCompletadas extends StatelessWidget {
  const VistaCompletadas({super.key, required this.controlador});

  final ControladorEntregas controlador;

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
    if (c.cargando && c.completadas.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (c.completadas.isEmpty) {
      return const EstadoMensaje(
        icono: Icons.history_outlined,
        titulo: 'Aún no hay entregas completadas',
        detalle:
            'Aquí verás lo que completes durante los últimos 7 días.',
      );
    }
    final lista = c.completadasFiltradas;
    final tema = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: RefreshIndicator(
          onRefresh: c.cargar,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lo que completaste esta semana',
                      style: tema.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Entregas completadas en los últimos 7 días. '
                      'Toca una para ver todo su detalle.',
                      style: tema.textTheme.bodyLarge?.copyWith(
                        color: tema.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (c.filtro.hayFiltros(conPeriodo: false))
                FiltrosActivos(
                  controlador: c,
                  conPeriodo: false,
                  mostradas: lista.length,
                  total: c.completadas.length,
                ),
              if (lista.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: EstadoMensaje(
                    icono: Icons.search_off_outlined,
                    titulo: 'Ninguna entrega coincide',
                    detalle: 'Prueba con otra búsqueda o quita algún filtro.',
                  ),
                )
              else
                for (final entrega in lista) ...[
                  _TarjetaCompletada(
                    key: ValueKey(entrega.id),
                    entrega: entrega,
                    materia: c.nombreMateria(entrega.materiaId),
                    cuando: etiquetaCompletada(entrega.completadaEn!, c.ahora),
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

class _TarjetaCompletada extends StatefulWidget {
  const _TarjetaCompletada({
    super.key,
    required this.entrega,
    required this.materia,
    required this.cuando,
  });

  final Entrega entrega;
  final String materia;
  final String cuando;

  @override
  State<_TarjetaCompletada> createState() => _EstadoTarjetaCompletada();
}

class _EstadoTarjetaCompletada extends State<_TarjetaCompletada> {
  bool _desplegada = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final entrega = widget.entrega;
    final colorNivel = colorDeImportancia(entrega.importancia, esquema);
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
        onTap: () => setState(() => _desplegada = !_desplegada),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                          widget.materia,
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
                                color: esquema.primary.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.check_circle_outline,
                                    size: 14,
                                    color: esquema.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    widget.cuando,
                                    style:
                                        tema.textTheme.labelMedium?.copyWith(
                                      color: esquema.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.flag_outlined,
                                  size: 16,
                                  color: colorNivel,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  entrega.importancia.etiqueta,
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: colorNivel,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      _desplegada ? Icons.expand_less : Icons.expand_more,
                      color: esquema.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.topCenter,
                child: _desplegada
                    ? _informacion(context, entrega)
                    : const SizedBox(width: double.infinity),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _informacion(BuildContext context, Entrega entrega) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14, right: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Divider(height: 1, color: esquema.outlineVariant),
          const SizedBox(height: 12),
          FilaDato(
            titulo: 'Fecha límite',
            valor: Text(
              formatearFechaHora(entrega.fechaLimite),
              style: tema.textTheme.bodyLarge,
            ),
          ),
          FilaDato(
            titulo: 'Completada el',
            valor: Text(
              formatearFechaHora(entrega.completadaEn!),
              style: tema.textTheme.bodyLarge,
            ),
          ),
          FilaDato(
            titulo: 'Descripción',
            valor: entrega.descripcion == null
                ? Text(
                    'Sin descripción',
                    style: tema.textTheme.bodyLarge?.copyWith(
                      color: esquema.onSurfaceVariant,
                      fontStyle: FontStyle.italic,
                    ),
                  )
                : Text(entrega.descripcion!, style: tema.textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
