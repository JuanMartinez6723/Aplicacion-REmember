import 'package:flutter/material.dart';

import '../domain/calendario.dart';
import '../domain/modelos.dart';
import 'componentes.dart';
import 'controlador_entregas.dart';
import 'tema.dart';

/// Calendario mensual con las fechas límite de las entregas pendientes.
///
/// Cada día con entregas muestra un punto por entrega (del color de su
/// importancia). Al tocar un día se listan sus entregas debajo, y al tocar una
/// entrega se abre su detalle. La búsqueda, la materia y la importancia de la
/// barra lateral también se aplican aquí (el rango de plazo no).
class VistaCalendario extends StatefulWidget {
  const VistaCalendario({
    super.key,
    required this.controlador,
    required this.alAbrir,
  });

  final ControladorEntregas controlador;
  final ValueChanged<Entrega> alAbrir;

  @override
  State<VistaCalendario> createState() => _EstadoVistaCalendario();
}

class _EstadoVistaCalendario extends State<VistaCalendario> {
  static const List<String> _etiquetasSemana = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];

  late DateTime _mes;
  late DateTime _dia;

  @override
  void initState() {
    super.initState();
    final hoy = soloFecha(widget.controlador.ahora);
    _mes = primerDiaDelMes(hoy);
    _dia = hoy;
  }

  DateTime get _hoy => soloFecha(widget.controlador.ahora);

  /// Cambia de mes: se selecciona hoy si está en ese mes y, si no, el día 1.
  void _irAMes(DateTime mes) {
    final nuevo = primerDiaDelMes(mes);
    setState(() {
      _mes = nuevo;
      final hoy = _hoy;
      _dia = (hoy.year == nuevo.year && hoy.month == nuevo.month) ? hoy : nuevo;
    });
  }

  void _elegirDia(DateTime dia) {
    setState(() {
      _dia = dia;
      // Tocar un día gris (del mes vecino) lleva a ese mes.
      if (dia.month != _mes.month || dia.year != _mes.year) {
        _mes = primerDiaDelMes(dia);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controlador,
      builder: (context, _) {
        final c = widget.controlador;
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
        if (c.cargando && c.pendientes.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final entregas = c.pendientesParaCalendario;
        final grupos = agruparPorDia(entregas);
        final delDia = grupos[_dia] ?? const <Entrega>[];
        final dias = diasDeLaCuadricula(_mes);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                _CabeceraMes(
                  mes: _mes,
                  alAnterior: () => _irAMes(sumarMeses(_mes, -1)),
                  alSiguiente: () => _irAMes(sumarMeses(_mes, 1)),
                  alHoy: () => _irAMes(_hoy),
                ),
                if (c.filtro.hayFiltros(conPeriodo: false))
                  FiltrosActivos(
                    controlador: c,
                    conPeriodo: false,
                    mostradas: entregas.length,
                    total: c.pendientes.length,
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final etiqueta in _etiquetasSemana)
                      Expanded(
                        child: Center(
                          child: Text(
                            etiqueta,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                for (var semana = 0; semana < dias.length ~/ 7; semana++)
                  Row(
                    children: [
                      for (final dia in dias.skip(semana * 7).take(7))
                        Expanded(
                          child: _CeldaDia(
                            dia: dia,
                            delMes: dia.month == _mes.month,
                            esHoy: dia == _hoy,
                            seleccionado: dia == _dia,
                            entregas: grupos[dia] ?? const <Entrega>[],
                            alTocar: () => _elegirDia(dia),
                          ),
                        ),
                    ],
                  ),
                const SizedBox(height: 20),
                Text(
                  descripcionDelDia(_dia),
                  key: const Key('titulo-dia'),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (delDia.isEmpty)
                  Text(
                    'No hay entregas este día',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  )
                else
                  for (final entrega in delDia) ...[
                    TarjetaEntrega(
                      entrega: entrega,
                      materia: c.nombreMateria(entrega.materiaId),
                      etiqueta: c.etiquetaPlazo(entrega),
                      alAbrir: () => widget.alAbrir(entrega),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CabeceraMes extends StatelessWidget {
  const _CabeceraMes({
    required this.mes,
    required this.alAnterior,
    required this.alSiguiente,
    required this.alHoy,
  });

  final DateTime mes;
  final VoidCallback alAnterior;
  final VoidCallback alSiguiente;
  final VoidCallback alHoy;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Mes anterior',
            onPressed: alAnterior,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Text(
              tituloDelMes(mes),
              key: const Key('titulo-mes'),
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Mes siguiente',
            onPressed: alSiguiente,
            icon: const Icon(Icons.chevron_right),
          ),
          TextButton(
            key: const Key('boton-hoy'),
            onPressed: alHoy,
            child: const Text('Hoy'),
          ),
        ],
      ),
    );
  }
}

class _CeldaDia extends StatelessWidget {
  const _CeldaDia({
    required this.dia,
    required this.delMes,
    required this.esHoy,
    required this.seleccionado,
    required this.entregas,
    required this.alTocar,
  });

  static const int _maxPuntos = 3;

  final DateTime dia;
  final bool delMes;
  final bool esHoy;
  final bool seleccionado;
  final List<Entrega> entregas;
  final VoidCallback alTocar;

  String get _clave =>
      '${dia.year}-${dia.month.toString().padLeft(2, '0')}-'
      '${dia.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final colorNumero = esHoy
        ? esquema.onPrimary
        : delMes
        ? esquema.onSurface
        : esquema.onSurfaceVariant.withValues(alpha: 0.5);
    final cantidad = entregas.length;
    return Semantics(
      button: true,
      selected: seleccionado,
      label:
          '${dia.day} de ${nombresMeses[dia.month - 1]}, '
          '${cantidad == 0
              ? 'sin entregas'
              : cantidad == 1
              ? '1 entrega'
              : '$cantidad entregas'}',
      excludeSemantics: true,
      child: InkWell(
        key: Key('dia-$_clave'),
        borderRadius: BorderRadius.circular(12),
        onTap: alTocar,
        child: Container(
          height: 58,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: seleccionado
                ? esquema.primary.withValues(alpha: 0.12)
                : null,
            border: Border.all(
              color: seleccionado ? esquema.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: esHoy ? esquema.primary : null,
                ),
                child: Text(
                  '${dia.day}',
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: colorNumero,
                    fontWeight: esHoy || seleccionado
                        ? FontWeight.w800
                        : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 8,
                child: cantidad == 0
                    ? null
                    : Row(
                        key: Key('marca-$_clave'),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final entrega in entregas.take(_maxPuntos))
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 1.5,
                              ),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colorDeImportancia(
                                  entrega.importancia,
                                  esquema,
                                ),
                              ),
                            ),
                          if (cantidad > _maxPuntos)
                            Text(
                              '+',
                              style: TextStyle(
                                fontSize: 9,
                                height: 1,
                                fontWeight: FontWeight.w800,
                                color: esquema.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
