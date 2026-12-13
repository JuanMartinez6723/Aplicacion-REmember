import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'controlador_entregas.dart';
import 'formato.dart';
import 'formulario_entrega.dart';
import 'tema.dart';

/// Detalle de una entrega pendiente: toda su información y las acciones
/// Completar, Editar y Eliminar.
///
/// Si la entrega se completa o se elimina desde aquí, la pantalla se cierra y
/// devuelve el aviso que la lista debe mostrar ("Entrega completada"...).
class PantallaDetalleEntrega extends StatefulWidget {
  const PantallaDetalleEntrega({
    super.key,
    required this.controlador,
    required this.entregaId,
  });

  final ControladorEntregas controlador;
  final String entregaId;

  @override
  State<PantallaDetalleEntrega> createState() => _EstadoPantallaDetalle();
}

class _EstadoPantallaDetalle extends State<PantallaDetalleEntrega> {
  /// Acción en curso ('completar' o 'eliminar'). Mientras haya una, los
  /// botones quedan deshabilitados para no repetir la petición.
  String? _enCurso;
  bool _cerrando = false;

  Entrega? _buscar() {
    for (final entrega in widget.controlador.pendientes) {
      if (entrega.id == widget.entregaId) return entrega;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controlador,
      builder: (context, _) {
        final entrega = _buscar();
        if (entrega == null) {
          // La entrega ya no está entre las pendientes (por ejemplo, se
          // actualizó la lista y ya estaba completada): se vuelve a la lista.
          if (_enCurso == null && !_cerrando) {
            _cerrando = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) Navigator.of(context).pop();
            });
          }
          return const Scaffold();
        }
        return _contenido(context, entrega);
      },
    );
  }

  Widget _contenido(BuildContext context, Entrega entrega) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final c = widget.controlador;
    final etiqueta = c.etiquetaPlazo(entrega);
    final colores = coloresDePlazo(etiqueta, tema.brightness);
    final colorNivel = colorDeImportancia(entrega.importancia, esquema);
    final ocupado = _enCurso != null;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: tema.scaffoldBackgroundColor,
        scrolledUnderElevation: 0,
        title: Text(
          'Detalle de la entrega',
          style: tema.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  entrega.titulo,
                  style: tema.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  c.nombreMateria(entrega.materiaId),
                  style: tema.textTheme.titleMedium?.copyWith(
                    color: esquema.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colores.fondo,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      etiqueta,
                      style: tema.textTheme.labelLarge?.copyWith(
                        color: colores.texto,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _Dato(
                  icono: Icons.calendar_today_outlined,
                  titulo: 'Fecha límite',
                  valor: Text(
                    formatearFechaHora(entrega.fechaLimite),
                    style: tema.textTheme.bodyLarge,
                  ),
                ),
                const SizedBox(height: 14),
                _Dato(
                  icono: Icons.flag_outlined,
                  titulo: 'Importancia',
                  valor: Text(
                    entrega.importancia.etiqueta,
                    style: tema.textTheme.bodyLarge?.copyWith(
                      color: colorNivel,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _Dato(
                  icono: Icons.notes_outlined,
                  titulo: 'Descripción',
                  valor: entrega.descripcion == null
                      ? Text(
                          'Sin descripción',
                          style: tema.textTheme.bodyLarge?.copyWith(
                            color: esquema.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      : Text(
                          entrega.descripcion!,
                          style: tema.textTheme.bodyLarge,
                        ),
                ),
                const SizedBox(height: 28),
                FilledButton(
                  key: const Key('boton-completar'),
                  onPressed: ocupado ? null : () => _completar(entrega),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(54),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_enCurso == 'completar')
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        const Icon(Icons.check_circle_outline),
                      const SizedBox(width: 10),
                      const Text('Completar entrega'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('boton-editar'),
                        onPressed: ocupado ? null : () => _editar(entrega),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Editar'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          side: BorderSide(color: esquema.outlineVariant),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        key: const Key('boton-eliminar'),
                        onPressed: ocupado ? null : () => _eliminar(entrega),
                        icon: _enCurso == 'eliminar'
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.delete_outline),
                        label: const Text('Eliminar'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          foregroundColor: esquema.error,
                          side: BorderSide(
                            color: esquema.error.withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editar(Entrega entrega) async {
    final guardado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FormularioEntrega(
          controlador: widget.controlador,
          entrega: entrega,
        ),
      ),
    );
    if (guardado == true && mounted) _mostrarAviso('Cambios guardados');
  }

  Future<void> _completar(Entrega entrega) async {
    if (_enCurso != null) return;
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
    if (confirmado != true || !mounted) return;
    setState(() => _enCurso = 'completar');
    final error = await widget.controlador.completarEntrega(entrega.id);
    _terminar(error, 'Entrega completada');
  }

  Future<void> _eliminar(Entrega entrega) async {
    if (_enCurso != null) return;
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (contextoDialogo) {
        final esquema = Theme.of(contextoDialogo).colorScheme;
        return AlertDialog(
          title: const Text('¿Eliminar esta entrega?'),
          content: Text(
            '"${entrega.titulo}" se borrará para siempre. Esta acción no se '
            'puede deshacer.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(contextoDialogo).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: esquema.error,
                foregroundColor: esquema.onError,
              ),
              onPressed: () => Navigator.of(contextoDialogo).pop(true),
              child: const Text('Sí, eliminar'),
            ),
          ],
        );
      },
    );
    if (confirmado != true || !mounted) return;
    setState(() => _enCurso = 'eliminar');
    final error = await widget.controlador.eliminarEntrega(entrega.id);
    _terminar(error, 'Entrega eliminada');
  }

  /// Si la acción salió bien se cierra el detalle con el aviso; si falló, se
  /// quedan los datos en pantalla y se explica el motivo.
  void _terminar(String? error, String avisoExito) {
    if (!mounted) return;
    if (error == null) {
      _cerrando = true;
      Navigator.of(context).pop(avisoExito);
      return;
    }
    setState(() => _enCurso = null);
    _mostrarAviso(error);
  }

  void _mostrarAviso(String texto) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(texto)));
  }
}

class _Dato extends StatelessWidget {
  const _Dato({
    required this.icono,
    required this.titulo,
    required this.valor,
  });

  final IconData icono;
  final String titulo;
  final Widget valor;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, size: 20, color: esquema.onSurfaceVariant),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: tema.textTheme.labelMedium?.copyWith(
                  color: esquema.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              valor,
            ],
          ),
        ),
      ],
    );
  }
}
