import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'componentes.dart';
import 'controlador_entregas.dart';
import 'dialogo_nueva_materia.dart';
import 'dialogo_renombrar_materia.dart';

/// Gestión de materias: crear, renombrar y eliminar.
///
/// R5: una materia con entregas pendientes no se puede eliminar; el rechazo se
/// explica con el mensaje del servicio.
class PantallaMaterias extends StatefulWidget {
  const PantallaMaterias({super.key, required this.controlador});

  final ControladorEntregas controlador;

  @override
  State<PantallaMaterias> createState() => _EstadoPantallaMaterias();
}

class _EstadoPantallaMaterias extends State<PantallaMaterias> {
  Future<void> _crear() async {
    final materia = await showDialog<Materia>(
      context: context,
      builder: (_) => DialogoNuevaMateria(controlador: widget.controlador),
    );
    if (materia != null && mounted) _aviso('Materia creada');
  }

  Future<void> _renombrar(Materia materia) async {
    final guardado = await showDialog<bool>(
      context: context,
      builder: (_) => DialogoRenombrarMateria(
        controlador: widget.controlador,
        materia: materia,
      ),
    );
    if (guardado == true && mounted) _aviso('Materia renombrada');
  }

  Future<void> _eliminar(Materia materia) async {
    final confirmada = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Eliminar esta materia?'),
        content: Text(
          'Se eliminará "${materia.nombre}" y también su historial de '
          'entregas completadas. Esta acción no se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexto).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const Key('confirmar-eliminar-materia'),
            onPressed: () => Navigator.of(contexto).pop(true),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );
    if (confirmada != true || !mounted) return;
    final error = await widget.controlador.eliminarMateria(materia.id);
    if (!mounted) return;
    _aviso(error ?? 'Materia eliminada');
  }

  void _aviso(String texto) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(texto)));
  }

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Gestionar materias')),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('boton-nueva-materia'),
        backgroundColor: esquema.primary,
        foregroundColor: esquema.onPrimary,
        onPressed: _crear,
        icon: const Icon(Icons.add),
        label: const Text('Nueva materia'),
      ),
      body: ListenableBuilder(
        listenable: widget.controlador,
        builder: (context, _) {
          final materias = widget.controlador.materias;
          if (materias.isEmpty) {
            return const EstadoMensaje(
              icono: Icons.folder_open_outlined,
              titulo: 'Aún no tienes materias',
              detalle: 'Crea una para empezar a registrar entregas.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            itemCount: materias.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final materia = materias[i];
              final pendientes = widget.controlador.pendientesDe(materia.id);
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  title: Text(
                    materia.nombre,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(_textoPendientes(pendientes)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('renombrar-${materia.id}'),
                        tooltip: 'Renombrar',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _renombrar(materia),
                      ),
                      IconButton(
                        key: Key('eliminar-materia-${materia.id}'),
                        tooltip: 'Eliminar',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _eliminar(materia),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _textoPendientes(int n) {
    if (n == 0) return 'Sin entregas pendientes';
    if (n == 1) return '1 entrega pendiente';
    return '$n entregas pendientes';
  }
}
