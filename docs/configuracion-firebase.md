# Configurar Firebase (una sola vez)

Lo hace **una persona del equipo** con su cuenta de Google y después invita a
los demás en *Configuración del proyecto → Usuarios y permisos*.

## 1. Crear el proyecto

1. Entra a <https://console.firebase.google.com> → **Crear proyecto**.
2. Nombre: `herpy` (o el que quieran). Google Analytics no es necesario.

## 2. Realtime Database

1. Menú **Compilación → Realtime Database → Crear base de datos**.
2. Ubicación: **Estados Unidos (us-central1)**.
3. Elige **Iniciar en modo bloqueado** (las reglas reales las pegamos en el paso 4).
4. Copia la URL que aparece arriba, algo como
   `https://herpy-xxxx-default-rtdb.firebaseio.com`. La necesita el ESP32.

## 3. Authentication (cuentas)

1. **Compilación → Authentication → Comenzar → Correo electrónico/contraseña → Habilitar**.
2. En la pestaña **Usuarios → Agregar usuario**, crea:
   - Una cuenta por integrante (Gael, Eros, Charly, el herpetólogo…), para entrar a la app.
   - Una cuenta **por cada ESP32**, por ejemplo `terrario1@herpy.local` con una
     contraseña larga. El correo no tiene que existir.

## 4. Reglas de seguridad

En **Realtime Database → Reglas**, borra lo que haya, pega el contenido de
[`firebase/database.rules.json`](../firebase/database.rules.json) y da **Publicar**.

En resumen: solo usuarios con sesión pueden leer y escribir, se valida que los
comandos sean `true`/`false` y que el historial no se pueda modificar una vez
escrito.

## 5. Datos iniciales

En **Realtime Database → Datos**, menú **⋮ → Importar JSON** y elige
[`firebase/datos-iniciales.json`](../firebase/datos-iniciales.json).
Esto crea 3 especies de ejemplo, un sujeto y `terrario-1`.

> ⚠️ Importar en la raíz **reemplaza toda la base**. Úsenlo solo al inicio.

Los rangos de las especies son de referencia; ajústenlos con el herpetólogo.

## 6. Conectar la app (FlutterFire)

Necesitan [Node.js](https://nodejs.org) y [Flutter](https://docs.flutter.dev/get-started/install) instalados.

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli

cd app
flutterfire configure --platforms=android,ios
```

Escoge el proyecto `herpy`. El comando genera:

- `app/lib/firebase_options.dart` (reemplaza el archivo de relleno)
- `app/android/app/google-services.json`
- `app/ios/Runner/GoogleService-Info.plist`

Estos archivos **sí se pueden subir al repo**: no son contraseñas, solo
identifican el proyecto (la seguridad la dan las reglas del paso 4). Así el
resto del equipo no tiene que repetir este paso.

## 7. Datos para el ESP32

En **Configuración del proyecto (⚙️) → General** copia la **Clave de API web**
(si no aparece, agrega una app web con el botón `</>` y vuelve a ver).
Con eso, la URL del paso 2 y la cuenta del paso 3 se llena
`firmware/herpy-esp32/config.h` (ver [hardware.md](hardware.md)).

## 8. (Opcional) Alertas push con la app cerrada

Sin este paso la app **sí avisa**, pero solo mientras está abierta o en segundo
plano reciente (notificaciones locales). Para que el herpetólogo reciba alertas
aunque la app esté cerrada se usa la Cloud Function de [`functions/`](../functions/):

1. Cambia el proyecto al plan **Blaze** (pide tarjeta; el uso de este proyecto
   cabe en la capa gratuita). Pongan una **alerta de presupuesto** de $1 USD en
   Google Cloud para estar tranquilos.
2. Desde la raíz del repo:
   ```bash
   firebase use --add          # elige el proyecto herpy
   cd functions && npm install && cd ..
   firebase deploy --only functions
   ```
3. Android funciona de inmediato. iOS necesita una llave APNs de una cuenta de
   Apple Developer (de pago), así que en el iPhone de prueba solo habrá
   notificaciones locales. Para la demo es suficiente.
