import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'informacion_app.dart';

/// "Acerca de / Ayuda": qué es la aplicación, cómo usarla y qué reglas aplica,
/// explicadas en lenguaje simple.
class PantallaAyuda extends StatelessWidget {
  const PantallaAyuda({super.key});

  static const List<(String, String)> _pasos = [
    (
      'Crea tus materias',
      'En el menú, "Gestionar materias" te deja crear, renombrar y eliminar. '
          'También puedes crear una al registrar una entrega.',
    ),
    (
      'Registra tus entregas',
      'Con el botón "Nueva entrega" eliges la materia, el título y la fecha '
          'límite. La descripción es opcional y la importancia es media si no '
          'eliges otra.',
    ),
    (
      'Registra tu horario',
      'En "Horario de clases" agregas las clases de cada materia por día y '
          'hora. Así los bloques de estudio nunca se cruzan con ellas.',
    ),
    (
      'Elige cuánto insistir',
      'Al registrar una entrega indica las horas estimadas y el nivel de '
          'recordatorio: suave, normal o intensivo. Los avisos aparecen en '
          '"Recordatorios" y, si lo activas, como notificación del navegador.',
    ),
    (
      'Reserva bloques de estudio',
      'En el detalle de una entrega, "Sugerir bloques" propone ratos libres '
          'antes de la fecha límite, o puedes agregar uno a mano.',
    ),
    (
      'Busca y filtra',
      'Arriba del menú está la búsqueda: filtra mientras escribes. Al tocarla '
          'aparecen los filtros por materia, importancia y plazo.',
    ),
    (
      'Mira el calendario',
      'En "Calendario" ves el mes completo: los puntos marcan los días con '
          'fechas límite y, al tocar un día, aparecen sus entregas.',
    ),
    (
      'Completa lo que ya hiciste',
      'Toca una entrega para ver su detalle y márcala como completada. '
          'Aparecerá en "Completadas" durante 7 días.',
    ),
  ];

  static const List<(String, String)> _reglas = [
    (
      'Fecha futura',
      'La fecha límite de una entrega debe ser posterior al momento actual: no se aceptan fechas que ya pasaron.',
    ),
    (
      'Sin entregas repetidas',
      'No puede haber dos entregas con el mismo título en la misma materia '
          '(da igual mayúsculas o espacios).',
    ),
    (
      'Completadas, protegidas',
      'Una entrega completada no se puede completar otra vez ni editar.',
    ),
    (
      'Eliminar solo pendientes',
      'Solo se pueden eliminar entregas pendientes. Las completadas se '
          'conservan como registro.',
    ),
    (
      'Materias con pendientes',
      'Una materia con entregas pendientes no se puede eliminar. Si solo '
          'tiene completadas, se elimina con ellas.',
    ),
    (
      'Bloques sin cruces',
      'Un bloque de estudio no puede cruzarse con una clase ni con otro '
          'bloque; sí puede empezar justo cuando el anterior termina.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Acerca de / Ayuda')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            nombreApp,
            style: tema.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            descripcionApp,
            style: tema.textTheme.titleSmall?.copyWith(
              color: esquema.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Versión $versionApp',
            key: const Key('texto-version'),
            style: tema.textTheme.bodyMedium?.copyWith(
              color: esquema.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Organiza las entregas de la universidad: qué debes entregar, '
            'cuándo vence cada una y qué ya completaste.',
          ),
          const SizedBox(height: 8),
          Text(autorApp, style: tema.textTheme.bodyMedium),
          Text(
            cursoApp,
            style: tema.textTheme.bodySmall?.copyWith(
              color: esquema.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              leading: const Icon(Icons.code),
              title: const Text('Código fuente'),
              subtitle: const Text(urlRepositorio),
              trailing: IconButton(
                key: const Key('copiar-enlace'),
                tooltip: 'Copiar enlace',
                icon: const Icon(Icons.copy_outlined),
                onPressed: () async {
                  final mensajero = ScaffoldMessenger.of(context);
                  await Clipboard.setData(
                    const ClipboardData(text: urlRepositorio),
                  );
                  mensajero.hideCurrentSnackBar();
                  mensajero.showSnackBar(
                    const SnackBar(content: Text('Enlace copiado')),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          const _Titulo('Cómo usarla'),
          for (var i = 0; i < _pasos.length; i++)
            _Item(marca: '${i + 1}', titulo: _pasos[i].$1, texto: _pasos[i].$2),
          const SizedBox(height: 24),
          const _Titulo('Reglas que aplica'),
          for (var i = 0; i < _reglas.length; i++)
            _Item(
              marca: 'R${i + 1}',
              titulo: _reglas[i].$1,
              texto: _reglas[i].$2,
            ),
        ],
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        texto,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.marca, required this.titulo, required this.texto});

  final String marca;
  final String titulo;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: esquema.primary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              marca,
              style: TextStyle(
                color: esquema.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: tema.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: esquema.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
