import 'notificador_base.dart';
import 'notificador_stub.dart'
    if (dart.library.js_interop) 'notificador_web.dart'
    as plataforma;

export 'notificador_base.dart';

/// El notificador de la plataforma actual: el del navegador en la web, uno que
/// no hace nada en las demás.
Notificador crearNotificador() => plataforma.crearNotificadorPlataforma();
