// ARCHIVO DE RELLENO.
//
// Este archivo se REEMPLAZA corriendo, desde la carpeta app/:
//
//     flutterfire configure
//
// (ver docs/configuracion-firebase.md). Mientras no lo hagan, la app
// compila pero truena al arrancar con el mensaje de abajo.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform => throw UnsupportedError(
    'Falta configurar Firebase: corre "flutterfire configure" en app/ '
    '(ver docs/configuracion-firebase.md).',
  );
}
