import 'package:flutter/material.dart';

import '../domain/filtro_entregas.dart';
import '../domain/modelos.dart';
import 'controlador_entregas.dart';

/// Secciones de la aplicación a las que se llega desde la barra lateral.
enum VistaInicio { pendientes, calendario, completadas }

/// Contenido de la barra lateral: búsqueda (con sus filtros desplegables),
/// navegación y el cambio de tema. La búsqueda y los filtros se guardan en el controlador, así que se
/// conservan al cerrar la barra.
class BarraLateral extends StatefulWidget {
  const BarraLateral({
    super.key,
    required this.controlador,
    required this.modoTema,
    required this.vista,
    required this.alElegirVista,
    required this.alAbrirMaterias,
    required this.alAbrirHorario,
    required this.alAbrirBloques,
    required this.alAbrirAyuda,
  });

  final ControladorEntregas controlador;
  final ValueNotifier<ThemeMode> modoTema;
  final VistaInicio vista;
  final ValueChanged<VistaInicio> alElegirVista;
  final VoidCallback alAbrirMaterias;
  final VoidCallback alAbrirHorario;
  final VoidCallback alAbrirBloques;
  final VoidCallback alAbrirAyuda;

  @override
  State<BarraLateral> createState() => _EstadoBarraLateral();
}

class _EstadoBarraLateral extends State<BarraLateral> {
  late final TextEditingController _busqueda;

  /// Las opciones de filtrado se despliegan al tocar la barra de búsqueda.
  /// Si ya hay filtros activos al abrir el panel, se muestran de entrada.
  late bool _verFiltros;

  @override
  void initState() {
    super.initState();
    _busqueda = TextEditingController(text: widget.controlador.filtro.texto);
    _verFiltros = widget.controlador.filtro.hayFiltros(
      conPeriodo: widget.vista == VistaInicio.pendientes,
    );
    widget.controlador.addListener(_sincronizarBusqueda);
  }

  @override
  void dispose() {
    widget.controlador.removeListener(_sincronizarBusqueda);
    _busqueda.dispose();
    super.dispose();
  }

  /// Si el filtro cambia desde fuera (por ejemplo, "Limpiar filtros"), el
  /// campo de búsqueda muestra el texto nuevo.
  void _sincronizarBusqueda() {
    final texto = widget.controlador.filtro.texto;
    if (_busqueda.text != texto) _busqueda.text = texto;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controlador,
      builder: (context, _) {
        final c = widget.controlador;
        final tema = Theme.of(context);
        final esquema = tema.colorScheme;
        final enPendientes = widget.vista == VistaInicio.pendientes;
        final filtro = c.filtro;
        return SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
            children: [
              TextField(
                key: const Key('campo-busqueda'),
                controller: _busqueda,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Buscar por título o descripción',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: filtro.texto.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Borrar búsqueda',
                          icon: const Icon(Icons.close),
                          onPressed: () =>
                              c.cambiarFiltro(filtro.copiarCon(texto: '')),
                        ),
                  isDense: true,
                  filled: true,
                  fillColor: esquema.surface,
                  border: _borde(esquema.outlineVariant),
                  enabledBorder: _borde(esquema.outlineVariant),
                  focusedBorder: _borde(esquema.primary, ancho: 1.5),
                ),
                onTap: () {
                  if (!_verFiltros) setState(() => _verFiltros = true);
                },
                // Búsqueda en tiempo real: la lista se actualiza con cada letra.
                onChanged: (texto) =>
                    c.cambiarFiltro(filtro.copiarCon(texto: texto)),
              ),
              if (_verFiltros) ...[
                const SizedBox(height: 16),
                if (c.materias.isNotEmpty)
                  _GrupoFiltro<String>(
                    titulo: 'Materia',
                    opciones: [
                      for (final m in c.materias)
                        (valor: m.id, texto: m.nombre),
                    ],
                    seleccionado: filtro.materiaId,
                    alCambiar: (id) =>
                        c.cambiarFiltro(filtro.copiarCon(materiaId: id)),
                  ),
                _GrupoFiltro<Importancia>(
                  titulo: 'Importancia',
                  opciones: [
                    for (final n in Importancia.values.reversed)
                      (valor: n, texto: n.etiqueta),
                  ],
                  seleccionado: filtro.importancia,
                  alCambiar: (nivel) =>
                      c.cambiarFiltro(filtro.copiarCon(importancia: nivel)),
                ),
                if (enPendientes)
                  _GrupoFiltro<PeriodoFiltro>(
                    titulo: 'Plazo',
                    opciones: [
                      for (final p in PeriodoFiltro.values)
                        (valor: p, texto: p.etiqueta),
                    ],
                    seleccionado: filtro.periodo,
                    alCambiar: (periodo) =>
                        c.cambiarFiltro(filtro.copiarCon(periodo: periodo)),
                  ),
                Wrap(
                  children: [
                    if (filtro.hayFiltros(conPeriodo: enPendientes))
                      TextButton.icon(
                        key: const Key('limpiar-filtros-barra'),
                        onPressed: c.limpiarFiltros,
                        icon: const Icon(
                          Icons.filter_alt_off_outlined,
                          size: 20,
                        ),
                        label: const Text('Limpiar filtros'),
                      ),
                    TextButton.icon(
                      key: const Key('ocultar-filtros'),
                      onPressed: () => setState(() => _verFiltros = false),
                      icon: const Icon(Icons.expand_less, size: 20),
                      label: const Text('Ocultar filtros'),
                    ),
                  ],
                ),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1),
              ),
              _Destino(
                llave: const Key('nav-pendientes'),
                icono: Icons.pending_actions_outlined,
                texto: 'Pendientes',
                cantidad: c.pendientes.length,
                seleccionado: enPendientes,
                alTocar: () => widget.alElegirVista(VistaInicio.pendientes),
              ),
              const SizedBox(height: 4),
              _Destino(
                llave: const Key('nav-calendario'),
                icono: Icons.calendar_month_outlined,
                texto: 'Calendario',
                seleccionado: widget.vista == VistaInicio.calendario,
                alTocar: () => widget.alElegirVista(VistaInicio.calendario),
              ),
              const SizedBox(height: 4),
              _Destino(
                llave: const Key('nav-completadas'),
                icono: Icons.task_alt_outlined,
                texto: 'Completadas',
                cantidad: c.completadas.length,
                seleccionado: widget.vista == VistaInicio.completadas,
                alTocar: () => widget.alElegirVista(VistaInicio.completadas),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1),
              ),
              _Destino(
                llave: const Key('nav-materias'),
                icono: Icons.folder_outlined,
                texto: 'Gestionar materias',
                cantidad: c.materias.length,
                alTocar: widget.alAbrirMaterias,
              ),
              const SizedBox(height: 4),
              _Destino(
                llave: const Key('nav-horario'),
                icono: Icons.schedule_outlined,
                texto: 'Horario de clases',
                cantidad: c.horarios.length,
                alTocar: widget.alAbrirHorario,
              ),
              const SizedBox(height: 4),
              _Destino(
                llave: const Key('nav-bloques'),
                icono: Icons.event_note_outlined,
                texto: 'Bloques de estudio',
                cantidad: c.bloques.length,
                alTocar: widget.alAbrirBloques,
              ),
              const SizedBox(height: 4),
              _Destino(
                llave: const Key('nav-ayuda'),
                icono: Icons.help_outline,
                texto: 'Acerca de / Ayuda',
                alTocar: widget.alAbrirAyuda,
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1),
              ),
              _InterruptorTema(modoTema: widget.modoTema),
            ],
          ),
        );
      },
    );
  }

  OutlineInputBorder _borde(Color color, {double ancho = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color, width: ancho),
    );
  }
}

class _Destino extends StatelessWidget {
  const _Destino({
    required this.llave,
    required this.icono,
    required this.texto,
    this.cantidad,
    this.seleccionado = false,
    required this.alTocar,
  });

  final Key llave;
  final IconData icono;
  final String texto;
  final int? cantidad;
  final bool seleccionado;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return ListTile(
      key: llave,
      selected: seleccionado,
      selectedColor: esquema.primary,
      selectedTileColor: esquema.primary.withValues(alpha: 0.14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      minTileHeight: 52,
      leading: Icon(icono),
      title: Text(
        texto,
        style: TextStyle(
          fontWeight: seleccionado ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      trailing: cantidad == null
          ? null
          : Text(
              '$cantidad',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: seleccionado
                    ? esquema.primary
                    : esquema.onSurfaceVariant,
              ),
            ),
      onTap: alTocar,
    );
  }
}

/// Grupo de opciones tipo etiqueta: tocar la opción elegida la quita.
class _GrupoFiltro<T> extends StatelessWidget {
  const _GrupoFiltro({
    required this.titulo,
    required this.opciones,
    required this.seleccionado,
    required this.alCambiar,
  });

  final String titulo;
  final List<({T valor, String texto})> opciones;
  final T? seleccionado;
  final ValueChanged<T?> alCambiar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: tema.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: esquema.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final opcion in opciones)
                ChoiceChip(
                  label: Text(opcion.texto),
                  selected: seleccionado == opcion.valor,
                  showCheckmark: false,
                  backgroundColor: Colors.transparent,
                  selectedColor: esquema.primary.withValues(alpha: 0.16),
                  side: BorderSide(
                    color: seleccionado == opcion.valor
                        ? esquema.primary
                        : esquema.outlineVariant,
                  ),
                  labelStyle: TextStyle(
                    color: seleccionado == opcion.valor
                        ? esquema.primary
                        : esquema.onSurface,
                  ),
                  onSelected: (elegida) =>
                      alCambiar(elegida ? opcion.valor : null),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InterruptorTema extends StatelessWidget {
  const _InterruptorTema({required this.modoTema});

  final ValueNotifier<ThemeMode> modoTema;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: modoTema,
      builder: (context, modo, _) {
        final oscuro = modo != ThemeMode.light;
        return SwitchListTile(
          key: const Key('interruptor-tema'),
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          secondary: Icon(
            oscuro ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
          ),
          title: const Text('Modo oscuro'),
          value: oscuro,
          onChanged: (activo) {
            modoTema.value = activo ? ThemeMode.dark : ThemeMode.light;
          },
        );
      },
    );
  }
}
