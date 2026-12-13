import 'package:flutter/material.dart';

import '../domain/bloques.dart';
import 'controlador_entregas.dart';
import 'formato.dart';

/// Horario semanal de clases. Sirve para que los bloques de estudio nunca se
/// crucen con una clase.
class PantallaHorario extends StatelessWidget {
  const PantallaHorario({super.key, required this.controlador});

  final ControladorEntregas controlador;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return ListenableBuilder(
      listenable: controlador,
      builder: (context, _) {
        final c = controlador;
        return Scaffold(
          appBar: AppBar(
            backgroundColor: tema.scaffoldBackgroundColor,
            scrolledUnderElevation: 0,
            title: Text(
              'Horario de clases',
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('boton-agregar-clase'),
            onPressed: () => _agregar(context),
            icon: const Icon(Icons.add),
            label: const Text('Agregar clase'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: c.horarios.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        c.materias.isEmpty
                            ? 'Primero registra una materia; luego agrega aquí '
                                  'sus clases de la semana.'
                            : 'Aún no registras clases. Agrégalas para que los '
                                  'bloques de estudio no se crucen con ellas.',
                        key: const Key('horario-vacio'),
                        textAlign: TextAlign.center,
                        style: tema.textTheme.bodyLarge,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      children: [
                        for (var dia = 1; dia <= 7; dia++)
                          ..._delDia(context, dia),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _delDia(BuildContext context, int dia) {
    final clases =
        controlador.horarios.where((h) => h.diaSemana == dia).toList()
          ..sort((a, b) => a.inicioMin.compareTo(b.inicioMin));
    if (clases.isEmpty) return const [];
    final tema = Theme.of(context);
    return [
      Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Text(
          nombreDiaSemana(dia),
          style: tema.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: tema.colorScheme.primary,
          ),
        ),
      ),
      for (final clase in clases)
        ListTile(
          key: Key('clase-${clase.id}'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule_outlined),
          title: Text(controlador.nombreMateria(clase.materiaId)),
          subtitle: Text(rangoDeClase(clase)),
          trailing: IconButton(
            key: Key('borrar-clase-${clase.id}'),
            tooltip: 'Quitar clase',
            icon: const Icon(Icons.close),
            onPressed: () async {
              final error = await controlador.eliminarHorario(clase.id);
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(error)));
              }
            },
          ),
        ),
    ];
  }

  Future<void> _agregar(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _DialogoNuevaClase(controlador: controlador),
    );
  }
}

class _DialogoNuevaClase extends StatefulWidget {
  const _DialogoNuevaClase({required this.controlador});

  final ControladorEntregas controlador;

  @override
  State<_DialogoNuevaClase> createState() => _EstadoDialogoNuevaClase();
}

class _EstadoDialogoNuevaClase extends State<_DialogoNuevaClase> {
  String? _materiaId;
  int _dia = DateTime.monday;
  TimeOfDay _inicio = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _fin = const TimeOfDay(hour: 10, minute: 0);
  String? _error;
  bool _guardando = false;

  @override
  Widget build(BuildContext context) {
    final materias = widget.controlador.materias;
    return AlertDialog(
      title: const Text('Agregar clase'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (materias.isEmpty)
              const Text('Primero registra una materia.')
            else ...[
              const Text('Materia'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in materias)
                    ChoiceChip(
                      key: Key('clase-materia-${m.id}'),
                      label: Text(m.nombre),
                      selected: _materiaId == m.id,
                      onSelected: (_) => setState(() {
                        _materiaId = m.id;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Día'),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var d = 1; d <= 7; d++)
                    ChoiceChip(
                      key: Key('clase-dia-$d'),
                      label: Text(nombreDiaSemana(d).substring(0, 3)),
                      selected: _dia == d,
                      onSelected: (_) => setState(() {
                        _dia = d;
                        _error = null;
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('clase-inicio'),
                      onPressed: () => _elegirHora(inicio: true),
                      child: Text('Inicio ${_inicio.format(context)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('clase-fin'),
                      onPressed: () => _elegirHora(inicio: false),
                      child: Text('Fin ${_fin.format(context)}'),
                    ),
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const Key('clase-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('clase-guardar'),
          onPressed: _guardando || materias.isEmpty ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }

  Future<void> _elegirHora({required bool inicio}) async {
    final elegida = await showTimePicker(
      context: context,
      initialTime: inicio ? _inicio : _fin,
    );
    if (elegida == null) return;
    setState(() {
      if (inicio) {
        _inicio = elegida;
      } else {
        _fin = elegida;
      }
      _error = null;
    });
  }

  Future<void> _guardar() async {
    if (_materiaId == null) {
      setState(() => _error = 'Elige la materia de la clase.');
      return;
    }
    setState(() => _guardando = true);
    final error = await widget.controlador.registrarHorario(
      materiaId: _materiaId!,
      diaSemana: _dia,
      inicioMin: _inicio.hour * 60 + _inicio.minute,
      finMin: _fin.hour * 60 + _fin.minute,
    );
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _guardando = false;
        _error = error;
      });
    }
  }
}
