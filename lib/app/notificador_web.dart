import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'notificador_base.dart';

@JS('Notification')
extension type _Notificacion._(JSObject _) implements JSObject {
  external factory _Notificacion(String titulo, _Opciones opciones);

  external static String get permission;

  external static JSPromise<JSString> requestPermission();
}

extension type _Opciones._(JSObject _) implements JSObject {
  external factory _Opciones({String? body, String? tag});
}

/// Notificaciones del navegador. Solo se muestran si la persona dio permiso.
class NotificadorWeb implements Notificador {
  @override
  bool get disponible => globalContext.has('Notification');

  @override
  String get permiso => disponible ? _Notificacion.permission : 'denied';

  @override
  Future<String> pedirPermiso() async {
    if (!disponible) return 'denied';
    try {
      final resultado = await _Notificacion.requestPermission().toDart;
      return resultado.toDart;
    } catch (_) {
      return permiso;
    }
  }

  @override
  void mostrar(String titulo, String cuerpo, String etiqueta) {
    if (!disponible || permiso != 'granted') return;
    try {
      _Notificacion(titulo, _Opciones(body: cuerpo, tag: etiqueta));
    } catch (_) {
      // Si el navegador la rechaza, el aviso sigue visible dentro de la app.
    }
  }
}

Notificador crearNotificadorPlataforma() => NotificadorWeb();
