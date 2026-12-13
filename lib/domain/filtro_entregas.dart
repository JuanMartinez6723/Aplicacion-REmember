import 'modelos.dart';

/// Rango de plazo por el que se puede filtrar la lista de pendientes.
enum PeriodoFiltro {
  hoy('Hoy'),
  proximos7('Próximos 7 días'),
  vencidas('Vencidas');

  const PeriodoFiltro(this.etiqueta);

  final String etiqueta;
}

/// Búsqueda y filtros de la lista de entregas.
///
/// Es un valor inmutable: cada cambio crea un filtro nuevo con [copiarCon].
/// Todo lo que se activa se combina (una entrega debe cumplir todo a la vez).
class FiltroEntregas {
  static const Object _igual = Object();

  /// Texto que se busca en el título y en la descripción (sin distinguir
  /// mayúsculas ni tildes).
  final String texto;
  final String? materiaId;
  final Importancia? importancia;

  /// Solo se aplica a las pendientes; no tiene sentido para las completadas.
  final PeriodoFiltro? periodo;

  const FiltroEntregas({
    this.texto = '',
    this.materiaId,
    this.importancia,
    this.periodo,
  });

  static const FiltroEntregas ninguno = FiltroEntregas();

  /// Copia el filtro cambiando solo lo indicado. Para quitar un filtro se
  /// pasa `null` de forma explícita (por ejemplo, `materiaId: null`).
  FiltroEntregas copiarCon({
    String? texto,
    Object? materiaId = _igual,
    Object? importancia = _igual,
    Object? periodo = _igual,
  }) {
    return FiltroEntregas(
      texto: texto ?? this.texto,
      materiaId: identical(materiaId, _igual)
          ? this.materiaId
          : materiaId as String?,
      importancia: identical(importancia, _igual)
          ? this.importancia
          : importancia as Importancia?,
      periodo: identical(periodo, _igual)
          ? this.periodo
          : periodo as PeriodoFiltro?,
    );
  }

  /// Cuántos filtros hay activos. El rango de plazo solo cuenta en la vista
  /// de pendientes ([conPeriodo]).
  int cantidadActivos({bool conPeriodo = true}) {
    var total = 0;
    if (texto.trim().isNotEmpty) total++;
    if (materiaId != null) total++;
    if (importancia != null) total++;
    if (conPeriodo && periodo != null) total++;
    return total;
  }

  bool hayFiltros({bool conPeriodo = true}) =>
      cantidadActivos(conPeriodo: conPeriodo) > 0;

  /// Devuelve las entregas que cumplen el filtro, en el mismo orden. [ahora]
  /// viene del reloj inyectado para poder probar los rangos de plazo.
  List<Entrega> aplicar(
    List<Entrega> entregas,
    DateTime ahora, {
    bool conPeriodo = true,
  }) {
    final buscado = _normalizar(texto);
    return entregas.where((e) {
      if (materiaId != null && e.materiaId != materiaId) return false;
      if (importancia != null && e.importancia != importancia) return false;
      if (buscado.isNotEmpty) {
        final enTitulo = _normalizar(e.titulo).contains(buscado);
        final descripcion = e.descripcion;
        final enDescripcion =
            descripcion != null && _normalizar(descripcion).contains(buscado);
        if (!enTitulo && !enDescripcion) return false;
      }
      if (conPeriodo && periodo != null) {
        if (!_cumplePeriodo(e.fechaLimite, ahora)) return false;
      }
      return true;
    }).toList();
  }

  bool _cumplePeriodo(DateTime fechaLimite, DateTime ahora) {
    final limite = fechaLimite.toLocal();
    final actual = ahora.toLocal();
    final vencida = !limite.isAfter(actual);
    switch (periodo!) {
      case PeriodoFiltro.vencidas:
        return vencida;
      case PeriodoFiltro.hoy:
        return !vencida &&
            limite.year == actual.year &&
            limite.month == actual.month &&
            limite.day == actual.day;
      case PeriodoFiltro.proximos7:
        return !vencida &&
            !limite.isAfter(actual.add(const Duration(days: 7)));
    }
  }

  static const String _conTilde = 'áàäâéèëêíìïîóòöôúùüû';
  static const String _sinTilde = 'aaaaeeeeiiiioooouuuu';

  static String _normalizar(String texto) {
    final minusculas = texto.trim().toLowerCase();
    final salida = StringBuffer();
    for (final letra in minusculas.split('')) {
      final posicion = _conTilde.indexOf(letra);
      salida.write(posicion == -1 ? letra : _sinTilde[posicion]);
    }
    return salida.toString();
  }
}
