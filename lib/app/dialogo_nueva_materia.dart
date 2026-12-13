import 'package:flutter/material.dart';

import 'controlador_entregas.dart';

/// Diálogo para registrar una materia. Devuelve la materia creada.
class DialogoNuevaMateria extends StatefulWidget {
  const DialogoNuevaMateria({super.key, required this.controlador});

  final ControladorEntregas controlador;

  @override
  State<DialogoNuevaMateria> createState() => _EstadoDialogoNuevaMateria();
}

class _EstadoDialogoNuevaMateria extends State<DialogoNuevaMateria> {
  final TextEditingController _nombre = TextEditingController();
  bool _guardando = false;
  String? _error;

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
    final (materia, error) = await widget.controlador.registrarMateria(
      _nombre.text,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(materia);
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
      title: const Text('Nueva materia'),
      content: TextField(
        controller: _nombre,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: 'Ej. Estructuras de datos',
          errorText: _error,
          errorMaxLines: 3,
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _guardar(),
      ),
      actions: [
        TextButton(
          onPressed: _guardando ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
