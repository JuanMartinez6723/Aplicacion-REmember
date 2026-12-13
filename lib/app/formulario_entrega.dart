import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../domain/modelos.dart';
import 'controlador_entregas.dart';
import 'dialogo_nueva_materia.dart';
import 'formato.dart';

/// Formulario para registrar una entrega nueva o editar una existente.
///
/// Los mensajes de error se muestran dentro del formulario y lo que la persona
/// escribió se conserva, para que pueda corregir sin volver a empezar.
class FormularioEntrega extends StatefulWidget {
  const FormularioEntrega({super.key, required this.controlador, this.entrega});

  final ControladorEntregas controlador;

  /// Si es null, el formulario registra una entrega nueva.
  final Entrega? entrega;

  @override
  State<FormularioEntrega> createState() => _EstadoFormularioEntrega();
}

class _EstadoFormularioEntrega extends State<FormularioEntrega> {
  late final TextEditingController _titulo;
  late final TextEditingController _descripcion;
  late final TextEditingController _horas;
  late Importancia _importancia;
  late NivelRecordatorio _nivel;
  String? _materiaId;
  DateTime? _fecha;
  bool _fechaCambiada = false;
  bool _guardando = false;
  String? _error;

  bool get _editando => widget.entrega != null;

  @override
  void initState() {
    super.initState();
    _titulo = TextEditingController(text: widget.entrega?.titulo ?? '');
    _descripcion = TextEditingController(
      text: widget.entrega?.descripcion ?? '',
    );
    _horas = TextEditingController(
      text: widget.entrega?.horasEstimadas?.toString() ?? '',
    );
    _importancia = widget.entrega?.importancia ?? Importancia.media;
    _nivel = widget.entrega?.nivelRecordatorio ?? NivelRecordatorio.normal;
    _materiaId = widget.entrega?.materiaId;
    _fecha = widget.entrega?.fechaLimite;
  }

  @override
  void dispose() {
    _titulo.dispose();
    _descripcion.dispose();
    _horas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return ListenableBuilder(
      listenable: widget.controlador,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            backgroundColor: tema.scaffoldBackgroundColor,
            scrolledUnderElevation: 0,
            title: Text(
              _editando ? 'Editar entrega' : 'Nueva entrega',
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
                    _Etiqueta('Título'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _titulo,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _decoracion(
                        context,
                        'Ej. Taller 2 de estructuras',
                      ),
                      onChanged: (_) => _limpiarError(),
                    ),
                    const SizedBox(height: 20),
                    _Etiqueta('Materia'),
                    const SizedBox(height: 8),
                    _selectorMateria(context),
                    const SizedBox(height: 20),
                    _Etiqueta('Fecha límite'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _elegirFecha,
                      icon: const Icon(Icons.calendar_today_outlined, size: 20),
                      label: Text(
                        _fecha == null
                            ? 'Elegir fecha y hora'
                            : formatearFechaHora(_fecha!),
                      ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        alignment: Alignment.centerLeft,
                        foregroundColor: esquema.onSurface,
                        side: BorderSide(color: esquema.outlineVariant),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _Etiqueta('Importancia'),
                    const SizedBox(height: 8),
                    _selectorImportancia(context),
                    const SizedBox(height: 20),
                    _Etiqueta('Descripción (opcional)'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descripcion,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: Entrega.maxDescripcion,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _decoracion(
                        context,
                        'Detalles, enlaces o apuntes de la entrega',
                      ),
                      onChanged: (_) => _limpiarError(),
                    ),
                    const SizedBox(height: 20),
                    _Etiqueta('Horas estimadas de trabajo (opcional)'),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('campo-horas'),
                      controller: _horas,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _decoracion(
                        context,
                        'Ej. 4 (sirve para sugerir bloques de estudio)',
                      ),
                      onChanged: (_) => _limpiarError(),
                    ),
                    const SizedBox(height: 20),
                    _Etiqueta('Recordatorios'),
                    const SizedBox(height: 8),
                    _selectorNivel(context),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      _BannerError(mensaje: _error!),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _guardando ? null : _guardar,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _guardando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Guardar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _selectorMateria(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    final materias = widget.controlador.materias;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final materia in materias)
              ChoiceChip(
                label: Text(materia.nombre),
                selected: _materiaId == materia.id,
                showCheckmark: false,
                backgroundColor: Colors.transparent,
                selectedColor: esquema.primary.withValues(alpha: 0.16),
                side: BorderSide(
                  color: _materiaId == materia.id
                      ? esquema.primary
                      : esquema.outlineVariant,
                ),
                labelStyle: TextStyle(
                  color: _materiaId == materia.id
                      ? esquema.primary
                      : esquema.onSurface,
                ),
                onSelected: _editando
                    ? null
                    : (_) => setState(() {
                        _materiaId = materia.id;
                        _error = null;
                      }),
              ),
            if (!_editando)
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Nueva materia'),
                backgroundColor: Colors.transparent,
                side: BorderSide(color: esquema.outlineVariant),
                onPressed: _nuevaMateria,
              ),
          ],
        ),
        if (materias.isEmpty && !_editando) ...[
          const SizedBox(height: 8),
          Text(
            'Primero registra una materia.',
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: esquema.onSurfaceVariant),
          ),
        ],
      ],
    );
  }

  Widget _selectorImportancia(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final nivel in Importancia.values)
          ChoiceChip(
            label: Text(nivel.etiqueta),
            selected: _importancia == nivel,
            showCheckmark: false,
            backgroundColor: Colors.transparent,
            selectedColor: esquema.primary.withValues(alpha: 0.16),
            side: BorderSide(
              color: _importancia == nivel
                  ? esquema.primary
                  : esquema.outlineVariant,
            ),
            labelStyle: TextStyle(
              color: _importancia == nivel
                  ? esquema.primary
                  : esquema.onSurface,
            ),
            onSelected: (_) => setState(() {
              _importancia = nivel;
              _error = null;
            }),
          ),
      ],
    );
  }

  Widget _selectorNivel(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final nivel in NivelRecordatorio.values)
              ChoiceChip(
                key: Key('nivel-${nivel.valor}'),
                label: Text(nivel.etiqueta),
                selected: _nivel == nivel,
                showCheckmark: false,
                backgroundColor: Colors.transparent,
                selectedColor: esquema.primary.withValues(alpha: 0.16),
                side: BorderSide(
                  color: _nivel == nivel
                      ? esquema.primary
                      : esquema.outlineVariant,
                ),
                labelStyle: TextStyle(
                  color: _nivel == nivel ? esquema.primary : esquema.onSurface,
                ),
                onSelected: (_) => setState(() {
                  _nivel = nivel;
                  _error = null;
                }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Avisa ${_nivel.descripcion}.',
          key: const Key('descripcion-nivel'),
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: esquema.onSurfaceVariant),
        ),
      ],
    );
  }

  InputDecoration _decoracion(BuildContext context, String pista) {
    final esquema = Theme.of(context).colorScheme;
    final borde = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: esquema.outlineVariant),
    );
    return InputDecoration(
      hintText: pista,
      filled: true,
      fillColor: esquema.surface,
      border: borde,
      enabledBorder: borde,
      focusedBorder: borde.copyWith(
        borderSide: BorderSide(color: esquema.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  void _limpiarError() {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _nuevaMateria() async {
    final materia = await showDialog<Materia>(
      context: context,
      builder: (_) => DialogoNuevaMateria(controlador: widget.controlador),
    );
    if (materia != null && mounted) {
      setState(() {
        _materiaId = materia.id;
        _error = null;
      });
    }
  }

  Future<void> _elegirFecha() async {
    final inicial = _fecha ?? DateTime.now().add(const Duration(days: 1));
    final dia = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (dia == null || !mounted) return;
    final hora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(inicial),
    );
    if (hora == null || !mounted) return;
    final elegida = DateTime(
      dia.year,
      dia.month,
      dia.day,
      hora.hour,
      hora.minute,
    );
    setState(() {
      _fecha = elegida;
      // Volver a elegir la fecha original no cuenta como cambio: así una
      // entrega vencida puede editar su título sin que R1 rechace una fecha
      // que la persona no quiso modificar.
      _fechaCambiada = cambioLaFecha(widget.entrega?.fechaLimite, elegida);
      _error = null;
    });
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (_materiaId == null) {
      setState(() => _error = 'Elige la materia de la entrega.');
      return;
    }
    if (_fecha == null) {
      setState(() => _error = 'Elige la fecha límite.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    final error = _editando
        ? await widget.controlador.editarEntrega(
            widget.entrega!.id,
            titulo: _titulo.text,
            // Solo se envía la fecha si la persona la cambió: una entrega
            // vencida puede editar su título sin que la regla R1 la rechace.
            fechaLimite: _fechaCambiada ? _fecha : null,
            // El texto en blanco borra la descripción.
            descripcion: _descripcion.text,
            importancia: _importancia,
            horasEstimadas: int.tryParse(_horas.text.trim()),
            cambiarHorasEstimadas: true,
            nivelRecordatorio: _nivel,
          )
        : await widget.controlador.registrarEntrega(
            materiaId: _materiaId!,
            titulo: _titulo.text,
            fechaLimite: _fecha!,
            descripcion: _descripcion.text,
            importancia: _importancia,
            horasEstimadas: int.tryParse(_horas.text.trim()),
            nivelRecordatorio: _nivel,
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
}

class _Etiqueta extends StatelessWidget {
  const _Etiqueta(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Text(
      texto,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    );
  }
}

class _BannerError extends StatelessWidget {
  const _BannerError({required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: esquema.error.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 20, color: esquema.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(mensaje, style: TextStyle(color: esquema.error)),
          ),
        ],
      ),
    );
  }
}
