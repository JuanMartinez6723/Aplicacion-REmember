import 'bloques.dart';
import 'errores.dart';
import 'modelos.dart';
import 'registro.dart';
import 'reloj.dart';
import 'repositorio_entregas.dart';

/// Reglas de negocio del recorrido principal:
/// registrar materias y entregas, consultar pendientes, editar y completar.
///
/// Reglas:
///  R1. La fecha límite debe ser posterior al momento actual.
///  R2. No se repite una entrega con el mismo título en la misma materia.
///  R3. Una entrega completada no se puede completar de nuevo ni editar.
///  R4. Solo se pueden eliminar entregas pendientes; las completadas se
///      conservan como registro de lo que ya se hizo.
///  R5. Una materia con entregas pendientes no se puede eliminar. Si solo
///      tiene entregas completadas, se elimina junto con ellas.
///  R6. Un bloque de estudio no puede cruzarse con una clase ni con otro
///      bloque (pueden tocarse: uno empieza justo cuando el otro termina).
///
/// Las entregas completadas en los últimos [diasDeHistorial] días se
/// consultan con [completadasRecientes].
///
/// Además de las reglas, cada entrega puede llevar una descripción opcional
/// (hasta [Entrega.maxDescripcion] caracteres) y un nivel de importancia
/// (por defecto, media). Al completarla se guarda el momento en que ocurrió.
class ServicioEntregas {
  /// Cuántos días hacia atrás llega el historial de completadas.
  static const int diasDeHistorial = 7;

  final RepositorioEntregas _repositorio;
  final Reloj _reloj;
  final Registro _registro;

  ServicioEntregas(
    this._repositorio,
    this._reloj, {
    Registro registro = const RegistroSilencioso(),
  }) : _registro = registro;

  Future<Materia> registrarMateria(String nombre) async {
    final limpio = await _validarNombreMateria(nombre);
    final creada = await _repositorio.crearMateria(limpio);
    _registro.info('materia_registrada', {'materiaId': creada.id});
    return creada;
  }

  /// Cambia el nombre de una materia. No puede quedar vacío ni repetir el de
  /// otra materia (cambiar solo mayúsculas o espacios del propio nombre sí
  /// se permite).
  Future<Materia> renombrarMateria(String id, String nombre) async {
    await _obtenerMateria(id);
    final limpio = await _validarNombreMateria(nombre, ignorarId: id);
    final renombrada = await _repositorio.renombrarMateria(id, limpio);
    _registro.info('materia_renombrada', {'materiaId': id});
    return renombrada;
  }

  /// R5: elimina una materia que no tiene entregas pendientes. Sus entregas
  /// completadas se eliminan con ella.
  Future<void> eliminarMateria(String id) async {
    final materia = await _obtenerMateria(id);
    final entregas = await _repositorio.listarEntregas();
    final pendientes = entregas
        .where((e) => e.materiaId == id && !e.completada)
        .length;
    if (pendientes > 0) {
      _registro.advertencia('regla_rechazada', {
        'regla': 'R5',
        'operacion': 'eliminar_materia',
      });
      final texto = pendientes == 1
          ? '1 entrega pendiente'
          : '$pendientes entregas pendientes';
      throw ReglaDeNegocioException(
        'No se puede eliminar "${materia.nombre}" porque tiene $texto. '
        'Complétalas o elimínalas primero.',
      );
    }
    await _repositorio.eliminarMateria(id);
    _registro.info('materia_eliminada', {'materiaId': id});
  }

  Future<List<Materia>> listarMaterias() => _repositorio.listarMaterias();

  Future<Entrega> registrarEntrega({
    required String materiaId,
    required String titulo,
    required DateTime fechaLimite,
    String? descripcion,
    Importancia importancia = Importancia.media,
    int? horasEstimadas,
    NivelRecordatorio nivelRecordatorio = NivelRecordatorio.normal,
  }) async {
    _validarHoras(horasEstimadas);
    final tituloLimpio = _validarTitulo(titulo);
    final descripcionLimpia = _validarDescripcion(descripcion);
    final materia = await _repositorio.buscarMateria(materiaId);
    if (materia == null) {
      throw const ReglaDeNegocioException(
        'La materia seleccionada no existe. Elige o registra una materia.',
      );
    }
    _validarFechaFutura(fechaLimite);
    await _validarSinDuplicado(materiaId, tituloLimpio);
    final creada = await _repositorio.crearEntrega(
      materiaId: materiaId,
      titulo: tituloLimpio,
      fechaLimite: fechaLimite,
      descripcion: descripcionLimpia,
      importancia: importancia,
      horasEstimadas: horasEstimadas,
      nivelRecordatorio: nivelRecordatorio,
    );
    _registro.info('entrega_registrada', {'entregaId': creada.id});
    return creada;
  }

  /// Edita una entrega pendiente. Lo que se deja en `null` no cambia. Para la
  /// descripción, un texto en blanco la borra.
  Future<Entrega> editarEntrega(
    String id, {
    String? titulo,
    DateTime? fechaLimite,
    String? descripcion,
    Importancia? importancia,
    int? horasEstimadas,
    bool cambiarHorasEstimadas = false,
    NivelRecordatorio? nivelRecordatorio,
  }) async {
    if (cambiarHorasEstimadas) _validarHoras(horasEstimadas);
    final actual = await _obtenerEntrega(id);
    if (actual.completada) {
      _registro.advertencia('regla_rechazada', {
        'regla': 'R3',
        'operacion': 'editar',
      });
      throw const ReglaDeNegocioException(
        'No se puede editar una entrega que ya fue completada.',
      );
    }
    final nuevoTitulo = titulo == null ? actual.titulo : _validarTitulo(titulo);
    if (fechaLimite != null) {
      _validarFechaFutura(fechaLimite);
    }
    final nuevaDescripcion = descripcion == null
        ? null
        : _validarDescripcion(descripcion);
    await _validarSinDuplicado(actual.materiaId, nuevoTitulo, ignorarId: id);
    final editada = await _repositorio.actualizarEntrega(
      actual.copiarCon(
        titulo: nuevoTitulo,
        fechaLimite: fechaLimite,
        descripcion: nuevaDescripcion,
        cambiarDescripcion: descripcion != null,
        importancia: importancia,
        horasEstimadas: horasEstimadas,
        cambiarHorasEstimadas: cambiarHorasEstimadas,
        nivelRecordatorio: nivelRecordatorio,
      ),
    );
    _registro.info('entrega_editada', {'entregaId': editada.id});
    return editada;
  }

  /// Marca la entrega como completada. Se permite completar una entrega ya
  /// vencida (entregar tarde es mejor que no registrar la entrega).
  Future<Entrega> completarEntrega(String id) async {
    final actual = await _obtenerEntrega(id);
    if (actual.completada) {
      _registro.advertencia('regla_rechazada', {
        'regla': 'R3',
        'operacion': 'completar',
      });
      throw const ReglaDeNegocioException(
        'Esta entrega ya fue marcada como completada.',
      );
    }
    final completada = await _repositorio.actualizarEntrega(
      actual.copiarCon(completada: true, completadaEn: _reloj.ahora()),
    );
    _registro.info('entrega_completada', {'entregaId': completada.id});
    return completada;
  }

  /// R4: elimina una entrega pendiente de forma permanente. Las entregas
  /// completadas no se pueden eliminar.
  Future<void> eliminarEntrega(String id) async {
    final actual = await _obtenerEntrega(id);
    if (actual.completada) {
      _registro.advertencia('regla_rechazada', {
        'regla': 'R4',
        'operacion': 'eliminar',
      });
      throw const ReglaDeNegocioException(
        'No se puede eliminar una entrega que ya fue completada.',
      );
    }
    await _quitarEntregaDeBloques(id);
    await _repositorio.eliminarEntrega(id);
    _registro.info('entrega_eliminada', {'entregaId': id});
  }

  /// Entregas sin completar, de la fecha límite más cercana a la más lejana.
  Future<List<Entrega>> pendientes() async {
    final todas = await _repositorio.listarEntregas();
    final pendientes = todas.where((e) => !e.completada).toList();
    pendientes.sort((a, b) {
      final porFecha = a.fechaLimite.compareTo(b.fechaLimite);
      if (porFecha != 0) return porFecha;
      // Con la misma fecha límite se ordena por título, para que el orden
      // siempre sea el mismo.
      return _normalizar(a.titulo).compareTo(_normalizar(b.titulo));
    });
    return pendientes;
  }

  /// Entregas completadas en los últimos [diasDeHistorial] días, de la más
  /// reciente a la más antigua. El límite se cuenta desde "ahora" con el reloj
  /// inyectado: una completada hace exactamente 7 días todavía se incluye.
  /// Una entrega completada sin fecha de completado no se puede ubicar en el
  /// tiempo y no aparece.
  Future<List<Entrega>> completadasRecientes() async {
    final limite = _reloj.ahora().subtract(
      const Duration(days: diasDeHistorial),
    );
    final todas = await _repositorio.listarEntregas();
    final recientes = todas.where((e) {
      final completadaEn = e.completadaEn;
      return e.completada &&
          completadaEn != null &&
          !completadaEn.isBefore(limite);
    }).toList();
    recientes.sort((a, b) => b.completadaEn!.compareTo(a.completadaEn!));
    return recientes;
  }

  // ------------------------------------------------------ horario de clases

  Future<List<HorarioClase>> listarHorarios() => _repositorio.listarHorarios();

  /// Registra una clase semanal. [diaSemana] va de 1 (lunes) a 7 (domingo) y
  /// las horas son minutos desde la medianoche. No puede cruzarse con otra
  /// clase del mismo día.
  Future<HorarioClase> registrarHorario({
    required String materiaId,
    required int diaSemana,
    required int inicioMin,
    required int finMin,
  }) async {
    await _obtenerMateria(materiaId);
    if (diaSemana < 1 || diaSemana > 7) {
      throw const ReglaDeNegocioException('Elige el día de la clase.');
    }
    if (inicioMin < 0 || finMin > 24 * 60 || finMin <= inicioMin) {
      throw const ReglaDeNegocioException(
        'La hora de fin debe ser posterior a la hora de inicio.',
      );
    }
    final existentes = await _repositorio.listarHorarios();
    for (final otra in existentes) {
      if (otra.diaSemana == diaSemana &&
          inicioMin < otra.finMin &&
          otra.inicioMin < finMin) {
        throw ReglaDeNegocioException(
          'Esta clase se cruza con otra clase de ${rangoDeClase(otra)}.',
        );
      }
    }
    final creada = await _repositorio.crearHorario(
      materiaId: materiaId,
      diaSemana: diaSemana,
      inicioMin: inicioMin,
      finMin: finMin,
    );
    _registro.info('horario_registrado', {'horarioId': creada.id});
    return creada;
  }

  Future<void> eliminarHorario(String id) async {
    await _repositorio.eliminarHorario(id);
    _registro.info('horario_eliminado', {'horarioId': id});
  }

  // ------------------------------------------------------ bloques de estudio

  /// Bloques guardados, del más próximo al más lejano. Un bloque puede estar
  /// dedicado a varias entregas a la vez.
  Future<List<BloqueEstudio>> listarBloques() async {
    final todos = await _repositorio.listarBloques();
    // Un bloque sin entregas (se borraron todas) no tiene sentido: se ignora.
    final activos = todos.where((b) => b.entregaIds.isNotEmpty).toList();
    activos.sort((a, b) => a.inicio.compareTo(b.inicio));
    return activos;
  }

  /// R6: registra un bloque de estudio para una o varias entregas. No puede
  /// cruzarse con una clase ni con otro bloque, y debe terminar antes de la
  /// fecha límite de la entrega más cercana.
  Future<BloqueEstudio> registrarBloque({
    required List<String> entregaIds,
    required DateTime inicio,
    required DateTime fin,
  }) async {
    final ids = entregaIds.toSet().toList();
    await _validarBloque(ids, inicio, fin, exigirFuturo: true);
    final creado = await _repositorio.crearBloque(
      entregaIds: ids,
      inicio: inicio,
      fin: fin,
    );
    _registro.info('bloque_registrado', {'bloqueId': creado.id});
    return creado;
  }

  /// Edita un bloque: sus entregas o su horario. Lo que se deja en `null` no
  /// cambia. Se vuelve a aplicar R6 (sin contar el propio bloque).
  Future<BloqueEstudio> editarBloque(
    String id, {
    List<String>? entregaIds,
    DateTime? inicio,
    DateTime? fin,
  }) async {
    final bloques = await _repositorio.listarBloques();
    BloqueEstudio? actual;
    for (final b in bloques) {
      if (b.id == id) actual = b;
    }
    if (actual == null) {
      throw const ReglaDeNegocioException('El bloque indicado no existe.');
    }
    final nuevoInicio = inicio ?? actual.inicio;
    final nuevoFin = fin ?? actual.fin;
    final ids = (entregaIds ?? actual.entregaIds).toSet().toList();
    await _validarBloque(
      ids,
      nuevoInicio,
      nuevoFin,
      // Un bloque que ya empezó se puede reasignar a otras entregas sin que
      // "ya pasó" lo bloquee, siempre que no cambie su horario.
      exigirFuturo: nuevoInicio != actual.inicio,
      ignorarId: id,
    );
    final editado = await _repositorio.actualizarBloque(
      actual.copiarCon(entregaIds: ids, inicio: nuevoInicio, fin: nuevoFin),
    );
    _registro.info('bloque_editado', {'bloqueId': id});
    return editado;
  }

  Future<void> eliminarBloque(String id) async {
    await _repositorio.eliminarBloque(id);
    _registro.info('bloque_eliminado', {'bloqueId': id});
  }

  /// Guarda los bloques sugeridos de una entrega. Devuelve cuántos guardó.
  Future<int> generarBloques(String entregaId) =>
      generarBloquesDeVarias([entregaId]);

  /// Genera bloques compartidos para varias entregas a la vez: suma las horas
  /// que le faltan por reservar a cada una y reparte ese tiempo en huecos
  /// libres antes de la fecha límite más cercana. Cada bloque queda asociado a
  /// todas las entregas que aún necesitaban horas y su duración se reparte
  /// entre ellas. Devuelve cuántos bloques guardó.
  Future<int> generarBloquesDeVarias(List<String> entregaIds) async {
    final ids = entregaIds.toSet().toList();
    if (ids.isEmpty) {
      throw const ReglaDeNegocioException(
        'Elige al menos una entrega para generar bloques.',
      );
    }
    final entregas = <Entrega>[];
    for (final id in ids) {
      final e = await _obtenerEntrega(id);
      if (e.completada) {
        throw const ReglaDeNegocioException(
          'No se pueden agregar bloques a una entrega completada.',
        );
      }
      entregas.add(e);
    }
    final bloques = await _repositorio.listarBloques();
    var total = Duration.zero;
    final necesitan = <Entrega>[];
    for (final e in entregas) {
      final falta = horasPorCubrir(e, bloques);
      if (falta > Duration.zero) {
        total += falta;
        necesitan.add(e);
      }
    }
    if (necesitan.isEmpty) return 0;
    final limite = necesitan
        .map((e) => e.fechaLimite)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final sugeridos = calcularBloques(
      entrega: necesitan.first.copiarCon(fechaLimite: limite),
      ahora: _reloj.ahora(),
      clases: await _repositorio.listarHorarios(),
      bloquesExistentes: bloques,
      porCubrir: total,
    );
    for (final sugerido in sugeridos) {
      await registrarBloque(
        entregaIds: necesitan.map((e) => e.id).toList(),
        inicio: sugerido.inicio,
        fin: sugerido.fin,
      );
    }
    return sugeridos.length;
  }

  /// Sugiere y guarda bloques para todas las entregas pendientes con horas
  /// estimadas, empezando por la fecha límite más cercana. Devuelve cuántos
  /// bloques guardó.
  Future<int> generarBloquesDeTodas() async {
    final todas = await _repositorio.listarEntregas();
    var total = 0;
    for (final entrega in ordenarPorCercania(todas)) {
      if (entrega.horasEstimadas == null) continue;
      total += await generarBloques(entrega.id);
    }
    return total;
  }

  /// El momento actual según el reloj de la aplicación.
  DateTime get ahora => _reloj.ahora();

  /// Texto corto para mostrar el estado del plazo dentro de la aplicación.
  ///
  /// Las fechas se pasan a hora local antes de comparar los días: una base de
  /// datos puede devolver las fechas en UTC, y en Colombia (UTC-5) una entrega
  /// de las 9:00 p. m. de hoy sería "mañana" si se leyera el día en UTC.
  String etiquetaPlazo(Entrega entrega) {
    final ahora = _reloj.ahora().toLocal();
    final limite = entrega.fechaLimite.toLocal();
    if (!limite.isAfter(ahora)) {
      return 'Vencida';
    }
    final hoy = DateTime.utc(ahora.year, ahora.month, ahora.day);
    final diaLimite = DateTime.utc(limite.year, limite.month, limite.day);
    final dias = diaLimite.difference(hoy).inDays;
    if (dias == 0) return 'Vence hoy';
    if (dias == 1) return 'Vence mañana';
    return 'Vence en $dias días';
  }

  // ---------------------------------------------------------------- privados

  /// Quita la entrega de sus bloques: el bloque que era solo suyo se borra y
  /// los compartidos siguen con las demás entregas.
  Future<void> _quitarEntregaDeBloques(String entregaId) async {
    for (final b in await _repositorio.listarBloques()) {
      if (!b.entregaIds.contains(entregaId)) continue;
      final restantes = b.entregaIds.where((e) => e != entregaId).toList();
      if (restantes.isEmpty) {
        await _repositorio.eliminarBloque(b.id);
      } else {
        await _repositorio.actualizarBloque(b.copiarCon(entregaIds: restantes));
      }
    }
  }

  /// Reglas de un bloque (R6 y sus condiciones): entregas pendientes, horario
  /// válido y en el futuro, antes de la fecha límite más cercana y sin cruces.
  Future<void> _validarBloque(
    List<String> entregaIds,
    DateTime inicio,
    DateTime fin, {
    required bool exigirFuturo,
    String? ignorarId,
  }) async {
    if (entregaIds.isEmpty) {
      throw const ReglaDeNegocioException(
        'Elige al menos una entrega para el bloque.',
      );
    }
    DateTime? limite;
    for (final id in entregaIds) {
      final entrega = await _obtenerEntrega(id);
      if (entrega.completada) {
        throw const ReglaDeNegocioException(
          'No se pueden agregar bloques a una entrega completada.',
        );
      }
      if (limite == null || entrega.fechaLimite.isBefore(limite)) {
        limite = entrega.fechaLimite;
      }
    }
    if (!fin.isAfter(inicio)) {
      throw const ReglaDeNegocioException(
        'El bloque debe terminar después de la hora de inicio.',
      );
    }
    if (exigirFuturo && inicio.isBefore(_reloj.ahora())) {
      throw const ReglaDeNegocioException(
        'El bloque ya pasó; elige un momento futuro.',
      );
    }
    if (fin.isAfter(limite!)) {
      throw ReglaDeNegocioException(
        entregaIds.length == 1
            ? 'El bloque debe terminar antes de la fecha límite de la entrega.'
            : 'El bloque debe terminar antes de la fecha límite de la entrega '
                  'más cercana.',
      );
    }
    final clase = claseQueSeCruza(
      inicio,
      fin,
      await _repositorio.listarHorarios(),
    );
    if (clase != null) {
      _registro.advertencia('regla_rechazada', {'regla': 'R6'});
      throw ReglaDeNegocioException(
        'Este bloque se cruza con tu clase de ${rangoDeClase(clase)}',
      );
    }
    final otros = (await _repositorio.listarBloques()).where(
      (b) => b.id != ignorarId,
    );
    final otro = bloqueQueSeCruza(inicio, fin, otros);
    if (otro != null) {
      _registro.advertencia('regla_rechazada', {'regla': 'R6'});
      throw ReglaDeNegocioException(
        'Este bloque se cruza con otro bloque de estudio de '
        '${horaCorta(otro.inicio)} a ${horaCorta(otro.fin)}',
      );
    }
  }

  Future<Materia> _obtenerMateria(String id) async {
    final materia = await _repositorio.buscarMateria(id);
    if (materia == null) {
      throw const ReglaDeNegocioException('La materia indicada no existe.');
    }
    return materia;
  }

  /// El nombre no puede estar vacío ni repetir el de otra materia (sin
  /// distinguir mayúsculas ni espacios). Devuelve el nombre sin espacios
  /// sobrantes.
  Future<String> _validarNombreMateria(
    String nombre, {
    String? ignorarId,
  }) async {
    final limpio = nombre.trim();
    if (limpio.isEmpty) {
      throw const ReglaDeNegocioException(
        'El nombre de la materia no puede estar vacío.',
      );
    }
    final existentes = await _repositorio.listarMaterias();
    final repetida = existentes.any(
      (m) => m.id != ignorarId && _normalizar(m.nombre) == _normalizar(limpio),
    );
    if (repetida) {
      throw ReglaDeNegocioException('Ya existe una materia llamada "$limpio".');
    }
    return limpio;
  }

  Future<Entrega> _obtenerEntrega(String id) async {
    final entrega = await _repositorio.buscarEntrega(id);
    if (entrega == null) {
      throw const ReglaDeNegocioException('La entrega indicada no existe.');
    }
    return entrega;
  }

  String _validarTitulo(String titulo) {
    final limpio = titulo.trim();
    if (limpio.isEmpty) {
      throw const ReglaDeNegocioException(
        'El título de la entrega no puede estar vacío.',
      );
    }
    return limpio;
  }

  /// La descripción es opcional: en blanco equivale a no tener descripción.
  /// Devuelve el texto sin espacios sobrantes, o `null` si quedó vacío.
  String? _validarDescripcion(String? descripcion) {
    final limpia = descripcion?.trim() ?? '';
    if (limpia.isEmpty) return null;
    if (limpia.length > Entrega.maxDescripcion) {
      throw const ReglaDeNegocioException(
        'La descripción no puede superar los ${Entrega.maxDescripcion} '
        'caracteres.',
      );
    }
    return limpia;
  }

  void _validarHoras(int? horas) {
    if (horas == null) return;
    if (horas < Entrega.minHorasEstimadas ||
        horas > Entrega.maxHorasEstimadas) {
      throw const ReglaDeNegocioException(
        'Las horas estimadas deben estar entre ${Entrega.minHorasEstimadas} y '
        '${Entrega.maxHorasEstimadas}.',
      );
    }
  }

  /// R1: la fecha límite debe ser estrictamente posterior a "ahora".
  void _validarFechaFutura(DateTime fechaLimite) {
    if (!fechaLimite.isAfter(_reloj.ahora())) {
      _registro.advertencia('regla_rechazada', {'regla': 'R1'});
      throw const ReglaDeNegocioException(
        'La fecha límite ya pasó; elige una fecha futura.',
      );
    }
  }

  /// R2: no se repite el título dentro de la misma materia.
  Future<void> _validarSinDuplicado(
    String materiaId,
    String titulo, {
    String? ignorarId,
  }) async {
    final entregas = await _repositorio.listarEntregas();
    final repetida = entregas.any(
      (e) =>
          e.materiaId == materiaId &&
          e.id != ignorarId &&
          _normalizar(e.titulo) == _normalizar(titulo),
    );
    if (repetida) {
      _registro.advertencia('regla_rechazada', {'regla': 'R2'});
      throw ReglaDeNegocioException(
        'Ya existe una entrega llamada "$titulo" en esta materia.',
      );
    }
  }

  String _normalizar(String texto) => texto.trim().toLowerCase();
}
