import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'controlador_entregas.dart';

/// Diálogo para cambiar el nombre de una materia. Devuelve `true` si se
/// guardó el cambio.
class DialogoRenombrarMateria extends StatefulWidget {
  const DialogoRenombrarMateria({
    super.key,
    required this.controlador,
    required this.materia,
  });

  final ControladorEntregas controlador;
  final Materia materia;

  @override
  State<DialogoRenombrarMateria> createState() =>
      _EstadoDialogoRenombrarMateria();
}

class _EstadoDialogoRenombrarMateria extends State<DialogoRenombrarMateria> {
  late final TextEditingController _nombre;
  bool _guardando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nombre = TextEditingController(text: widget.materia.nombre);
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = await widget.controlador.renombrarMateria(
      widget.materia.id,
      _nombre.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _guardando = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Renombrar materia'),
      content: TextField(
        key: const Key('campo-nombre-materia'),
        controller: _nombre,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(errorText: _error, errorMaxLines: 3),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _guardar(),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('guardar-nombre-materia'),
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
