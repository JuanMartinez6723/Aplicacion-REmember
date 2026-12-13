import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/errores.dart';
import '../domain/modelos.dart';
import '../domain/registro.dart';
import '../domain/repositorio_entregas.dart';

/// Repositorio que guarda las materias y entregas en Supabase (Postgres).
///
/// Supabase es un servicio externo, así que cualquier fallo de red, tiempo
/// agotado o error del servidor se traduce en [ServicioNoDisponibleException]
/// con un mensaje comprensible. Los duplicados que detecta la base de datos
/// se traducen en [ReglaDeNegocioException].
class RepositorioSupabase implements RepositorioEntregas {
  static const Duration _tiempoMaximo = Duration(seconds: 10);
  static const String _codigoDuplicado = '23505';
  static const String _mensajeSinConexion =
      'No se pudo conectar con el servidor. Revisa tu conexión a internet e '
      'inténtalo de nuevo.';

  static final RegExp _formatoUuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final SupabaseClient _cliente;
  final Registro _registro;

  RepositorioSupabase(
    this._cliente, {
    Registro registro = const RegistroSilencioso(),
  }) : _registro = registro;

  @override
  Future<List<Materia>> listarMaterias() {
    return _ejecutar(() async {
      final filas = await _cliente.from('materias').select().order('nombre');
      return filas.map(_materiaDesde).toList();
    });
  }

  @override
  Future<Materia?> buscarMateria(String id) {
    if (!_formatoUuid.hasMatch(id)) return Future.value(null);
    return _ejecutar(() async {
      final fila = await _cliente
          .from('materias')
          .select()
          .eq('id', id)
          .maybeSingle();
      return fila == null ? null : _materiaDesde(fila);
    });
  }

  @override
  Future<Materia> crearMateria(String nombre) {
    return _ejecutar(() async {
      final fila = await _cliente
          .from('materias')
          .insert({'nombre': nombre})
          .select()
          .single();
      return _materiaDesde(fila);
    }, mensajeDuplicado: 'Ya existe una materia llamada "$nombre".');
  }

  @override
  Future<Materia> renombrarMateria(String id, String nombre) {
    return _ejecutar(() async {
      final filas = await _cliente
          .from('materias')
          .update({'nombre': nombre})
          .eq('id', id)
          .select();
      if (filas.isEmpty) {
        throw const ReglaDeNegocioException('La materia indicada no existe.');
      }
      return _materiaDesde(filas.first);
    }, mensajeDuplicado: 'Ya existe una materia llamada "$nombre".');
  }

  @override
  Future<void> eliminarMateria(String id) {
    return _ejecutar(() async {
      // Se pide la lista de filas borradas: si no se borró ninguna, o la
      // materia ya no existe o la base se negó porque tiene entregas
      // pendientes (ver supabase/schema.sql, segunda línea de defensa de R5).
      final filas = await _cliente
          .from('materias')
          .delete()
          .eq('id', id)
          .select();
      if (filas.isEmpty) {
        throw const ReglaDeNegocioException(
          'No se pudo eliminar la materia: ya no existe o tiene entregas '
          'pendientes.',
        );
      }
    });
  }

  @override
  Future<List<Entrega>> listarEntregas() {
    return _ejecutar(() async {
      final filas = await _cliente
          .from('entregas')
          .select()
          .order('fecha_limite');
      return filas.map(_entregaDesde).toList();
    });
  }

  @override
  Future<Entrega?> buscarEntrega(String id) {
    if (!_formatoUuid.hasMatch(id)) return Future.value(null);
    return _ejecutar(() async {
      final fila = await _cliente
          .from('entregas')
          .select()
          .eq('id', id)
          .maybeSingle();
      return fila == null ? null : _entregaDesde(fila);
    });
  }

  @override
  Future<Entrega> crearEntrega({
    required String materiaId,
    required String titulo,
    required DateTime fechaLimite,
    String? descripcion,
    Importancia importancia = Importancia.media,
    int? horasEstimadas,
    NivelRecordatorio nivelRecordatorio = NivelRecordatorio.normal,
  }) {
    return _ejecutar(
      () async {
        final fila = await _cliente
            .from('entregas')
            .insert({
              'materia_id': materiaId,
              'titulo': titulo,
              'fecha_limite': fechaLimite.toUtc().toIso8601String(),
              'descripcion': descripcion,
              'importancia': importancia.valor,
              'horas_estimadas': horasEstimadas,
              'nivel_recordatorio': nivelRecordatorio.valor,
            })
            .select()
            .single();
        return _entregaDesde(fila);
      },
      mensajeDuplicado:
          'Ya existe una entrega llamada "$titulo" en esta materia.',
    );
  }

  @override
  Future<Entrega> actualizarEntrega(Entrega entrega) {
    return _ejecutar(
      () async {
        // Se pide la lista de filas actualizadas (no una sola fila): si el
        // id ya no existe, la lista llega vacía. Con single() la base
        // respondería con un error que se confundiría con una falla del
        // servicio.
        final filas = await _cliente
            .from('entregas')
            .update({
              'titulo': entrega.titulo,
              'fecha_limite': entrega.fechaLimite.toUtc().toIso8601String(),
              'completada': entrega.completada,
              'descripcion': entrega.descripcion,
              'importancia': entrega.importancia.valor,
              'completada_en': entrega.completadaEn?.toUtc().toIso8601String(),
              'horas_estimadas': entrega.horasEstimadas,
              'nivel_recordatorio': entrega.nivelRecordatorio.valor,
            })
            .eq('id', entrega.id)
            .select();
        if (filas.isEmpty) {
          // La entrega ya no existe (por ejemplo, se borró desde otro
          // dispositivo entre la consulta y la edición). No es una falla de
          // disponibilidad del servicio, así que no se reporta como tal.
          throw const ReglaDeNegocioException('La entrega indicada no existe.');
        }
        return _entregaDesde(filas.first);
      },
      mensajeDuplicado:
          'Ya existe una entrega llamada "${entrega.titulo}" en esta materia.',
    );
  }

  @override
  Future<void> eliminarEntrega(String id) {
    return _ejecutar(() async {
      // Se pide la lista de filas borradas: si no se borró ninguna, la
      // entrega ya no existe. La base de datos solo permite borrar entregas
      // pendientes (ver supabase/schema.sql), así que una completada tampoco
      // se borraría aunque se saltaran las reglas del servicio.
      final filas = await _cliente
          .from('entregas')
          .delete()
          .eq('id', id)
          .select();
      if (filas.isEmpty) {
        throw const ReglaDeNegocioException('La entrega indicada no existe.');
      }
    });
  }

  @override
  Future<List<HorarioClase>> listarHorarios() {
    return _ejecutar(() async {
      final filas = await _cliente
          .from('horarios_clase')
          .select()
          .order('dia_semana')
          .order('inicio_min');
      return filas.map(_horarioDesde).toList();
    });
  }

  @override
  Future<HorarioClase> crearHorario({
    required String materiaId,
    required int diaSemana,
    required int inicioMin,
    required int finMin,
  }) {
    return _ejecutar(() async {
      final fila = await _cliente
          .from('horarios_clase')
          .insert({
            'materia_id': materiaId,
            'dia_semana': diaSemana,
            'inicio_min': inicioMin,
            'fin_min': finMin,
          })
          .select()
          .single();
      return _horarioDesde(fila);
    }, mensajeDuplicado: 'Ya existe esa clase en el horario.');
  }

  @override
  Future<void> eliminarHorario(String id) {
    return _ejecutar(() async {
      final filas = await _cliente
          .from('horarios_clase')
          .delete()
          .eq('id', id)
          .select();
      if (filas.isEmpty) {
        throw const ReglaDeNegocioException('La clase indicada no existe.');
      }
    });
  }

  @override
  Future<List<BloqueEstudio>> listarBloques() {
    return _ejecutar(() async {
      final filas = await _cliente
          .from('bloques_estudio')
          .select()
          .order('inicio');
      return filas.map(_bloqueDesde).toList();
    });
  }

  @override
  Future<BloqueEstudio> crearBloque({
    required String entregaId,
    required DateTime inicio,
    required DateTime fin,
  }) {
    return _ejecutar(() async {
      final fila = await _cliente
          .from('bloques_estudio')
          .insert({
            'entrega_id': entregaId,
            'inicio': inicio.toUtc().toIso8601String(),
            'fin': fin.toUtc().toIso8601String(),
          })
          .select()
          .single();
      return _bloqueDesde(fila);
    }, mensajeDuplicado: 'Ya existe un bloque en ese horario.');
  }

  @override
  Future<void> eliminarBloque(String id) {
    return _ejecutar(() async {
      final filas = await _cliente
          .from('bloques_estudio')
          .delete()
          .eq('id', id)
          .select();
      if (filas.isEmpty) {
        throw const ReglaDeNegocioException('El bloque indicado no existe.');
      }
    });
  }

  // ---------------------------------------------------------------- privados

  /// Ejecuta una operación y traduce los errores técnicos a errores del
  /// dominio que la interfaz puede mostrar.
  Future<T> _ejecutar<T>(
    Future<T> Function() accion, {
    String mensajeDuplicado = 'Ya existe un registro con esos datos.',
  }) async {
    try {
      return await accion().timeout(_tiempoMaximo);
    } on ReglaDeNegocioException {
      rethrow;
    } on PostgrestException catch (e) {
      if (e.code == _codigoDuplicado) {
        _registro.advertencia('duplicado_rechazado_por_base_de_datos');
        throw ReglaDeNegocioException(mensajeDuplicado);
      }
      _registrarFallo('postgrest', codigo: e.code);
      throw ServicioNoDisponibleException(_mensajeSinConexion, causa: e);
    } on TimeoutException catch (e) {
      _registrarFallo('tiempo_agotado');
      throw ServicioNoDisponibleException(_mensajeSinConexion, causa: e);
    } on Exception catch (e) {
      _registrarFallo('conexion');
      throw ServicioNoDisponibleException(_mensajeSinConexion, causa: e);
    }
  }

  /// Registra el fallo del servicio externo solo con su tipo y código. No se
  /// registra el mensaje de la excepción: puede incluir la dirección del
  /// servidor o datos enviados.
  void _registrarFallo(String tipo, {String? codigo}) {
    _registro.error('servicio_no_disponible', {
      'tipo': tipo,
      if (codigo != null) 'codigo': codigo,
    });
  }

  Materia _materiaDesde(Map<String, dynamic> fila) {
    return Materia(id: fila['id'] as String, nombre: fila['nombre'] as String);
  }

  HorarioClase _horarioDesde(Map<String, dynamic> fila) {
    return HorarioClase(
      id: fila['id'] as String,
      materiaId: fila['materia_id'] as String,
      diaSemana: fila['dia_semana'] as int,
      inicioMin: fila['inicio_min'] as int,
      finMin: fila['fin_min'] as int,
    );
  }

  BloqueEstudio _bloqueDesde(Map<String, dynamic> fila) {
    return BloqueEstudio(
      id: fila['id'] as String,
      entregaId: fila['entrega_id'] as String,
      inicio: DateTime.parse(fila['inicio'] as String).toLocal(),
      fin: DateTime.parse(fila['fin'] as String).toLocal(),
    );
  }

  Entrega _entregaDesde(Map<String, dynamic> fila) {
    return Entrega(
      id: fila['id'] as String,
      materiaId: fila['materia_id'] as String,
      titulo: fila['titulo'] as String,
      // La base devuelve la fecha en UTC; se pasa a la hora local de la persona.
      fechaLimite: DateTime.parse(fila['fecha_limite'] as String).toLocal(),
      completada: fila['completada'] as bool,
      descripcion: fila['descripcion'] as String?,
      importancia: Importancia.desde(fila['importancia'] as String?),
      horasEstimadas: fila['horas_estimadas'] as int?,
      nivelRecordatorio: NivelRecordatorio.desde(
        fila['nivel_recordatorio'] as String?,
      ),
      completadaEn: fila['completada_en'] == null
          ? null
          : DateTime.parse(fila['completada_en'] as String).toLocal(),
    );
  }
}
