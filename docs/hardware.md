# Hardware y firmware del ESP32

## Material del MVP

| Pieza | Notas |
|---|---|
| ESP32 DevKit (30 o 38 pines) | Cualquier ESP32 con WiFi |
| Sensor de temperatura y humedad | **DHT22** (barato) o **SHT31** (más preciso y estable con humedad alta). El firmware soporta los dos |
| Módulo de 2 relevadores 5 V | Uno para el calefactor y otro para el nebulizador |
| Calefactor | Tapete térmico o foco cerámico |
| Nebulizador | Vibrador ultrasónico (fogger) |

Los componentes definitivos se decidirán después; cambiar de sensor es
cambiar una línea en `config.h` (ver "Agregar otro sensor").

## Conexiones

| ESP32 | Va a |
|---|---|
| 3V3 | VCC del sensor |
| GND | GND del sensor y del módulo de relevadores |
| GPIO 4 | DATA del DHT22 (con resistencia de 10 kΩ a 3V3 si el módulo no la trae) |
| GPIO 21 / GPIO 22 | SDA / SCL del SHT31 |
| VIN (5 V) | VCC del módulo de relevadores |
| GPIO 26 | IN1 del relevador → **calefactor** |
| GPIO 27 | IN2 del relevador → **nebulizador** |

> ⚠️ **Seguridad eléctrica.** Si el calefactor va a 127 V AC, la parte de alto
> voltaje del relevador debe ir en una caja cerrada, con clavija y fusible, y
> nunca se toca con el equipo conectado. Para pruebas usen un foco o un LED en
> lugar del calefactor. Lo ideal es poner además un termostato mecánico en
> serie como respaldo por si el software falla.

## Subir el firmware

1. Instala el [IDE de Arduino 2](https://www.arduino.cc/en/software).
2. **Archivo → Preferencias → URLs adicionales**, agrega
   `https://espressif.github.io/arduino-esp32/package_esp32_index.json`
   y luego en **Herramientas → Placa → Gestor de placas** instala **esp32 de Espressif**.
3. En **Herramientas → Administrar bibliotecas** instala:
   - `ArduinoJson` (versión 7) de Benoit Blanchon
   - `DHT sensor library` de Adafruit (si usas DHT22)
   - `Adafruit SHT31 Library` (si usas SHT31)
4. Abre `firmware/herpy-esp32/herpy-esp32.ino`.
5. Copia `config.example.h` como **`config.h`** y llena WiFi, Firebase y el sensor.
   Para probar sin sensor deja `SENSOR_TIPO SENSOR_SIMULADO`.
6. Placa: **ESP32 Dev Module**, elige el puerto y dale **Subir**.
7. Abre el **Monitor serie** a 115200 baudios. Deberías ver algo como:
   ```
   [WiFi] Conectado, IP: 192.168.1.50
   [Firebase] Sesión iniciada
   T=26.1°C H=54.8% | Cal=0 Neb=0
   [Historial] Punto guardado
   ```

> La red WiFi debe tener salida a internet (Firebase está en la nube). Si la
> red de la escuela tiene portal de acceso, usen el hotspot de un celular.
> El ESP32 solo funciona con redes de **2.4 GHz**.

## Cómo funciona

Cada 3 segundos el ESP32:

1. Lee el sensor.
2. Lee `terrarios/<id>/comandos` (lo que pidió la app).
3. Aplica las **reglas de seguridad** y prende/apaga los relevadores.
4. Publica `lecturas/actual` y `estado` en una sola petición.

Cada 5 minutos guarda un punto en `historial/<id>`.

### Reglas de seguridad (ganan sobre la app)

| Situación | Qué hace |
|---|---|
| Temperatura ≥ `TEMP_CORTE_SEGURIDAD` | Apaga el calefactor |
| El sensor no responde | Apaga el calefactor |
| Nebulizador prendido más de `NEBULIZADOR_MAX_MS` | Lo apaga (hay que volver a pedirlo) |
| Sin comunicación con Firebase por `SIN_CONEXION_MAX_MS` | Apaga todo |

El motivo aparece en la app como "Aviso del terrario". En la fase 2 (modo
automático) el ESP32 podrá seguir controlando aunque se caiga el internet.

## Agregar otro sensor

En `sensores.h` todos los sensores implementan la misma "interfaz"
`SensorAmbiental` (igual que una `interface` en Java):

1. Crea una clase `class SensorAHT20 : public SensorAmbiental { ... }` con
   `iniciar()`, `leer()` y `nombre()`.
2. Agrega `#define SENSOR_AHT20 4` y su caso en `crearSensor()`.
3. En `config.h` pon `#define SENSOR_TIPO SENSOR_AHT20`.

El resto del firmware no cambia.
