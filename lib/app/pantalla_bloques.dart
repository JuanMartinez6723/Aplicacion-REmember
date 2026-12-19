import 'package:flutter/material.dart';

import '../domain/modelos.dart';
import 'controlador_entregas.dart';
import 'formato.dart';

/// Bloques de estudio guardados: se ven, se editan, se borran y se generan
/// eligiendo una o varias entregas. Un bloque puede servir a varias entregas.
class PantallaBloques extends StatelessWidget {
  const PantallaBloques({super.key, required this.controlador});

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
              'Bloques de estudio',
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            actions: [
              TextButton.icon(
                key: const Key('boton-generar-bloques'),
                onPressed: c.pendientes.isEmpty
                    ? null
                    : () => showDialog<void>(
                        context: context,
                        builder: (_) => _DialogoGenerar(controlador: c),
                      ),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Generar'),
              ),
              const SizedBox(width: 8),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('boton-nuevo-bloque'),
            onPressed: c.pendientes.isEmpty
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (_) => _DialogoBloque(controlador: c),
                  ),
            icon: const Icon(Icons.add),
            label: const Text('Nuevo bloque'),
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: c.bloques.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        c.pendientes.isEmpty
                            ? 'No tienes entregas pendientes. Registra una '
                                  'para poder planear bloques de estudio.'
                            : 'Aún no tienes bloques. Crea uno o genera '
                                  'bloques a partir de tus entregas.',
                        key: const Key('bloques-vacio'),
                        textAlign: TextAlign.center,
                        style: tema.textTheme.bodyLarge,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      children: [for (final b in c.bloques) _fila(context, b)],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _fila(BuildContext context, BloqueEstudio b) {
    final titulos = b.entregaIds.map(controlador.tituloEntrega).join(', ');
    return ListTile(
      key: Key('bloque-${b.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        b.entregaIds.length > 1
            ? Icons.library_books_outlined
            : Icons.event_note_outlined,
      ),
      title: Text(formatearRango(b.inicio, b.fin)),
      subtitle: Text(titulos),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: Key('editar-bloque-${b.id}'),
            tooltip: 'Editar bloque',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) =>
                  _DialogoBloque(controlador: controlador, bloque: b),
            ),
          ),
          IconButton(
            key: Key('borrar-bloque-${b.id}'),
            tooltip: 'Quitar bloque',
            icon: const Icon(Icons.close),
            onPressed: () async {
              final error = await controlador.eliminarBloque(b.id);
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(error)));
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Lista de casillas con las entregas pendientes.
class _ListaEntregas extends StatelessWidget {
  const _ListaEntregas({
    required this.entregas,
    required this.elegidas,
    required this.alCambiar,
    this.mostrarHoras = false,
  });

  final List<Entrega> entregas;
  final Set<String> elegidas;
  final void Function(String id, bool valor) alCambiar;
  final bool mostrarHoras;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final e in entregas)
          CheckboxListTile(
            key: Key('elegir-entrega-${e.id}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            value: elegidas.contains(e.id),
            onChanged: (v) => alCambiar(e.id, v ?? false),
            title: Text(e.titulo),
            subtitle: mostrarHoras && e.horasEstimadas != null
                ? Text('${e.horasEstimadas} h estimadas')
                : null,
          ),
      ],
    );
  }
}

class _DialogoBloque extends StatefulWidget {
  const _DialogoBloque({required this.controlador, this.bloque});

  final ControladorEntregas controlador;
  final BloqueEstudio? bloque;

  @override
  State<_DialogoBloque> createState() => _EstadoDialogoBloque();
}

class _EstadoDialogoBloque extends State<_DialogoBloque> {
  late DateTime _dia;
  late TimeOfDay _inicio;
  late TimeOfDay _fin;
  late final Set<String> _elegidas;
  String? _error;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final b = widget.bloque;
    if (b != null) {
      _dia = DateTime(b.inicio.year, b.inicio.month, b.inicio.day);
      _inicio = TimeOfDay.fromDateTime(b.inicio);
      _fin = TimeOfDay.fromDateTime(b.fin);
      _elegidas = {...b.entregaIds};
    } else {
      final ahora = widget.controlador.ahora;
      final manana = ahora.add(const Duration(days: 1));
      _dia = DateTime(manana.year, manana.month, manana.day);
      _inicio = const TimeOfDay(hour: 16, minute: 0);
      _fin = const TimeOfDay(hour: 17, minute: 0);
      _elegidas = {};
    }
  }

  DateTime _con(TimeOfDay t) =>
      DateTime(_dia.year, _dia.month, _dia.day, t.hour, t.minute);

  @override
  Widget build(BuildContext context) {
    final edita = widget.bloque != null;
    final c = widget.controlador;
    final entregas = c.pendientes;
    return AlertDialog(
      title: Text(edita ? 'Editar bloque' : 'Nuevo bloque'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Entregas (puedes elegir varias)'),
              _ListaEntregas(
                entregas: entregas,
                elegidas: _elegidas,
                alCambiar: (id, v) => setState(() {
                  v ? _elegidas.add(id) : _elegidas.remove(id);
                  _error = null;
                }),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('bloque-dia'),
                onPressed: _elegirDia,
                icon: const Icon(Icons.calendar_today_outlined, size: 18),
                label: Text(
                  '${nombreDiaSemana(_dia.weekday)} ${_dia.day}/${_dia.month}',
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('bloque-inicio'),
                      onPressed: () => _elegirHora(inicio: true),
                      child: Text('Inicio ${_inicio.format(context)}'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      key: const Key('bloque-fin'),
                      onPressed: () => _elegirHora(inicio: false),
                      child: Text('Fin ${_fin.format(context)}'),
                    ),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const Key('bloque-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('bloque-guardar'),
          onPressed: _guardando ? null : _guardar,
          child: const Text('Guardar'),
        ),
      ],
    );
  }

  Future<void> _elegirDia() async {
    final ahora = widget.controlador.ahora;
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final elegido = await showDatePicker(
      context: context,
      initialDate: _dia.isBefore(hoy) ? hoy : _dia,
      firstDate: hoy,
      lastDate: hoy.add(const Duration(days: 365)),
    );
    if (elegido == null) return;
    setState(() {
      _dia = elegido;
      _error = null;
    });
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
    if (_elegidas.isEmpty) {
      setState(() => _error = 'Elige al menos una entrega para el bloque.');
      return;
    }
    setState(() => _guardando = true);
    final c = widget.controlador;
    final ids = _elegidas.toList();
    final b = widget.bloque;
    final error = b == null
        ? await c.registrarBloque(
            entregaIds: ids,
            inicio: _con(_inicio),
            fin: _con(_fin),
          )
        : await c.editarBloque(
            b.id,
            entregaIds: ids,
            inicio: _con(_inicio),
            fin: _con(_fin),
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

class _DialogoGenerar extends StatefulWidget {
  const _DialogoGenerar({required this.controlador});

  final ControladorEntregas controlador;

  @override
  State<_DialogoGenerar> createState() => _EstadoDialogoGenerar();
}

class _EstadoDialogoGenerar extends State<_DialogoGenerar> {
  final Set<String> _elegidas = {};
  String? _error;
  bool _guardando = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.controlador;
    return AlertDialog(
      title: const Text('Generar bloques'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Elige una o varias entregas. Con varias, los bloques se '
                'comparten y su tiempo se reparte entre ellas.',
              ),
              const SizedBox(height: 8),
              _ListaEntregas(
                entregas: c.pendientes,
                elegidas: _elegidas,
                mostrarHoras: true,
                alCambiar: (id, v) => setState(() {
                  v ? _elegidas.add(id) : _elegidas.remove(id);
                  _error = null;
                }),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  key: const Key('generar-error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: const Key('generar-guardar'),
          onPressed: _guardando ? null : _generar,
          child: const Text('Generar'),
        ),
      ],
    );
  }

  Future<void> _generar() async {
    if (_elegidas.isEmpty) {
      setState(() => _error = 'Elige al menos una entrega.');
      return;
    }
    setState(() => _guardando = true);
    final (guardados, error) = await widget.controlador.generarBloquesDeVarias(
      _elegidas.toList(),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _guardando = false;
        _error = error;
      });
      return;
    }
    final mensajero = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    mensajero.showSnackBar(
      SnackBar(
        content: Text(
          guardados == 0
              ? 'No hizo falta crear bloques: ya cubren las horas estimadas '
                    'o no hay huecos libres.'
              : 'Se crearon $guardados bloques de estudio.',
        ),
      ),
    );
  }
}
