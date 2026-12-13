import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'controlador_entregas.dart';
import 'formato.dart';
import 'tema.dart';

/// Tarjeta de una entrega pendiente: título, materia, plazo, fecha e
/// importancia. Al tocarla se abre su detalle.
class TarjetaEntrega extends StatelessWidget {
  const TarjetaEntrega({
    super.key,
    required this.entrega,
    required this.materia,
    required this.etiqueta,
    required this.alAbrir,
  });

  final Entrega entrega;
  final String materia;
  final String etiqueta;
  final VoidCallback alAbrir;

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
        onTap: alAbrir,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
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
                          message:
                              'Importancia ${entrega.importancia.etiqueta}',
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.flag_outlined,
                                size: 16,
                                color: colorDeImportancia(
                                  entrega.importancia,
                                  esquema,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                entrega.importancia.etiqueta,
                                style: tema.textTheme.bodySmall?.copyWith(
                                  color: colorDeImportancia(
                                    entrega.importancia,
                                    esquema,
                                  ),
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
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.chevron_right,
                  color: esquema.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mensaje centrado con un ícono: carga fallida, lista vacía, sin resultados.
class EstadoMensaje extends StatelessWidget {
  const EstadoMensaje({
    super.key,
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
              if (accion != null) ...[const SizedBox(height: 20), accion!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Resumen de la búsqueda y los filtros activos, con una etiqueta por cada uno
/// (se pueden quitar de a uno) y un botón para limpiarlos todos. Se muestra
/// fuera de la barra lateral para que se note que la lista está filtrada.
class FiltrosActivos extends StatelessWidget {
  const FiltrosActivos({
    super.key,
    required this.controlador,
    required this.conPeriodo,
    required this.mostradas,
    required this.total,
  });

  final ControladorEntregas controlador;
  final bool conPeriodo;
  final int mostradas;
  final int total;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final c = controlador;
    final filtro = c.filtro;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (filtro.texto.trim().isNotEmpty)
                _EtiquetaFiltro(
                  texto: 'Búsqueda: "${filtro.texto.trim()}"',
                  alQuitar: () => c.cambiarFiltro(filtro.copiarCon(texto: '')),
                ),
              if (filtro.materiaId != null)
                _EtiquetaFiltro(
                  texto: 'Materia: ${c.nombreMateria(filtro.materiaId!)}',
                  alQuitar: () =>
                      c.cambiarFiltro(filtro.copiarCon(materiaId: null)),
                ),
              if (filtro.importancia != null)
                _EtiquetaFiltro(
                  texto: 'Importancia: ${filtro.importancia!.etiqueta}',
                  alQuitar: () =>
                      c.cambiarFiltro(filtro.copiarCon(importancia: null)),
                ),
              if (conPeriodo && filtro.periodo != null)
                _EtiquetaFiltro(
                  texto: 'Plazo: ${filtro.periodo!.etiqueta}',
                  alQuitar: () =>
                      c.cambiarFiltro(filtro.copiarCon(periodo: null)),
                ),
              TextButton(
                key: const Key('limpiar-filtros-lista'),
                onPressed: c.limpiarFiltros,
                child: const Text('Limpiar filtros'),
              ),
            ],
          ),
          Text(
            'Mostrando $mostradas de $total',
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _EtiquetaFiltro extends StatelessWidget {
  const _EtiquetaFiltro({required this.texto, required this.alQuitar});

  final String texto;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return InputChip(
      label: Text(texto),
      onDeleted: alQuitar,
      deleteButtonTooltipMessage: 'Quitar filtro',
      backgroundColor: esquema.primary.withValues(alpha: 0.12),
      side: BorderSide(color: esquema.primary.withValues(alpha: 0.5)),
    );
  }
}

/// Una fila "título pequeño + valor" para mostrar un dato de la entrega.
class FilaDato extends StatelessWidget {
  const FilaDato({super.key, required this.titulo, required this.valor});

  final String titulo;
  final Widget valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: tema.textTheme.labelMedium?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          valor,
        ],
      ),
    );
  }
}

/// Logo de REmember: un reloj de alarma con visto en un cuadro redondeado y
/// el nombre con "RE" resaltado. Con [compacto] solo se ve el ícono (para
/// pantallas angostas).
class LogoRemember extends StatelessWidget {
  const LogoRemember({super.key, this.compacto = false});

  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Semantics(
      label: 'REmember',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: esquema.primary,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              Icons.alarm_on_rounded,
              size: 22,
              color: esquema.onPrimary,
            ),
          ),
          if (!compacto) ...[
            const SizedBox(width: 10),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'RE',
                    style: TextStyle(
                      color: esquema.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const TextSpan(
                    text: 'member',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              style: tema.textTheme.titleLarge?.copyWith(letterSpacing: -0.3),
            ),
          ],
        ],
      ),
    );
  }
}
