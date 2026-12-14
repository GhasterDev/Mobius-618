# Herpy (app Flutter)

App para Android e iOS que muestra un terrario en vivo, avisa cuando la
temperatura o la humedad salen del rango de la especie, y permite prender o
apagar el calefactor y el nebulizador.

## Correrla

1. Instala [Flutter](https://docs.flutter.dev/get-started/install) y Android Studio
   (para el emulador o para instalar en un Android por USB).
2. Configura Firebase una vez: [docs/configuracion-firebase.md](../docs/configuracion-firebase.md).
3. Desde esta carpeta:
   ```bash
   flutter pub get
   flutter run
   ```
4. Entra con una de las cuentas creadas en Firebase Authentication.

Pruebas: `flutter test` · Revisión de código: `flutter analyze`.

### iPhone

Compilar para iOS requiere una Mac con Xcode. Con un Apple ID gratuito se
puede instalar la app en el iPhone de pruebas por 7 días sin tocar nada más del
teléfono: abrir `ios/Runner.xcworkspace` en Xcode, elegir el equipo
(*Signing & Capabilities*) y correr. Si no tienen Mac, todo se desarrolla y
prueba en Android y el iPhone se usa al final.

## Organización del código (`lib/`)

| Archivo | Para qué |
|---|---|
| `main.dart` | Arranca Firebase y decide si mostrar login o el terrario |
| `config.dart` | Id del terrario del MVP y tiempos de alertas |
| `models/` | Clases de datos (`Lectura`, `Especie`, `Terrario`, `EstadoActuadores`) |
| `services/herpy_repository.dart` | **Único** lugar que habla con la base de datos |
| `services/alertas.dart` | Compara una lectura con los rangos (lógica pura, con tests) |
| `services/notificaciones.dart` | Notificaciones locales y registro para push |
| `screens/` | Pantallas: login y terrario |
| `widgets/` | Piezas reutilizables: tarjeta de medición e interruptor de actuador |

### Dart para quien viene de Java

- Todo es un objeto, hay clases, herencia e interfaces, casi igual que en Java.
- `final` = variable que no se reasigna; `const` = constante en tiempo de compilación.
- `String?` significa "puede ser null"; Dart te obliga a revisarlo antes de usarlo.
- `Future<T>` es como `CompletableFuture<T>`; se usa con `async`/`await`.
- `Stream<T>` es una secuencia de valores en el tiempo. Firebase manda cada
  cambio de la base como un nuevo valor del stream, y la pantalla se redibuja.
- En Flutter **todo es un widget**. `StatelessWidget` no cambia;
  `StatefulWidget` tiene estado y se redibuja con `setState()`.
