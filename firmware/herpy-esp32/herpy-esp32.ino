// =====================================================================
//  Herpy - Firmware del terrario (ESP32)
//  Equipo Mobius 618
// ---------------------------------------------------------------------
//  Cada INTERVALO_SINCRONIZACION_MS (3 s):
//    1. Lee temperatura y humedad.
//    2. Lee los comandos que mandó la app (terrarios/<id>/comandos).
//    3. Aplica reglas de seguridad y prende/apaga los relevadores.
//    4. Publica la lectura y el estado real en Firebase.
//  Cada INTERVALO_HISTORIAL_MS (5 min) guarda un punto en historial/<id>.
//
//  Antes de compilar: copia config.example.h como config.h y llénalo.
//  Librerías (Administrador de librerías del IDE de Arduino):
//    - ArduinoJson (v7) de Benoit Blanchon
//    - DHT sensor library de Adafruit      (solo si usas DHT22)
//    - Adafruit SHT31 Library              (solo si usas SHT31)
// =====================================================================
#include <WiFi.h>

#include "config.h"
#include "sensores.h"
#include "actuadores.h"
#include "firebase_rest.h"

SensorAmbiental* sensor = nullptr;
Actuador calefactor(PIN_CALEFACTOR, RELE_ACTIVO_EN_BAJO);
Actuador nebulizador(PIN_NEBULIZADOR, RELE_ACTIVO_EN_BAJO);
FirebaseRest firebase;

const String RUTA_TERRARIO = String("terrarios/") + TERRARIO_ID;
const String RUTA_HISTORIAL = String("historial/") + TERRARIO_ID;

unsigned long ultimaSincronizacion = 0;
unsigned long ultimoHistorial = 0;
unsigned long ultimoContactoOk = 0;

// Lo que pidió la app (último comando recibido)
bool pideCalefactor = false;
bool pideNebulizador = false;

// ---------------------------------------------------------------------
void conectarWiFi() {
  if (WiFi.status() == WL_CONNECTED) return;
  Serial.printf("[WiFi] Conectando a %s", WIFI_SSID);
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  unsigned long inicio = millis();
  while (WiFi.status() != WL_CONNECTED && millis() - inicio < 15000) {
    delay(500);
    Serial.print(".");
  }
  Serial.println();
  if (WiFi.status() == WL_CONNECTED) {
    Serial.printf("[WiFi] Conectado, IP: %s\n", WiFi.localIP().toString().c_str());
  } else {
    Serial.println("[WiFi] No se pudo conectar, reintento en el siguiente ciclo");
  }
}

// Lee terrarios/<id>/comandos. Devuelve false si no hubo comunicación.
bool leerComandos() {
  JsonDocument doc;
  if (!firebase.get(RUTA_TERRARIO + "/comandos", doc)) return false;
  // Si el nodo no existe, Firebase responde null y todo queda apagado.
  pideCalefactor = doc["calefactor"] | false;
  pideNebulizador = doc["nebulizador"] | false;
  return true;
}

// Decide qué se prende realmente, aplicando las reglas de seguridad.
// Devuelve el motivo si alguna regla cambió lo que pidió la app.
String aplicarActuadores(const Lectura& l, bool hayConexion) {
  bool cal = pideCalefactor;
  bool neb = pideNebulizador;
  String motivo = "";

  if (!hayConexion) {
    cal = false;
    neb = false;
    motivo = "Sin conexión, actuadores apagados por seguridad";
  }
  if (cal && !l.ok) {
    cal = false;
    motivo = "Sensor sin respuesta, calefactor apagado";
  }
  if (cal && l.ok && l.temperatura >= TEMP_CORTE_SEGURIDAD) {
    cal = false;
    motivo = "Temperatura de corte alcanzada, calefactor apagado";
  }
  if (neb && nebulizador.msEncendido() >= NEBULIZADOR_MAX_MS) {
    neb = false;
    motivo = "Nebulizador apagado: alcanzó su tiempo máximo";
  }

  calefactor.encender(cal);
  nebulizador.encender(neb);
  return motivo;
}

void publicar(const Lectura& l, const String& motivo) {
  // Una sola petición PATCH actualiza los dos nodos (actualización multi-ruta).
  JsonDocument doc;
  JsonObject lectura = doc["lecturas/actual"].to<JsonObject>();
  if (l.ok) {
    lectura["temperatura"] = round(l.temperatura * 10) / 10.0;
    lectura["humedad"] = round(l.humedad * 10) / 10.0;
  }
  lectura["sensorOk"] = l.ok;
  lectura["sensor"] = sensor->nombre();
  lectura["ts"][".sv"] = "timestamp";  // {".sv":"timestamp"} = hora del servidor

  JsonObject estado = doc["estado"].to<JsonObject>();
  estado["calefactor"] = calefactor.encendido();
  estado["nebulizador"] = nebulizador.encendido();
  estado["motivo"] = motivo;
  estado["ip"] = WiFi.localIP().toString();
  estado["ts"][".sv"] = "timestamp";

  firebase.patch(RUTA_TERRARIO, doc);
}

void guardarHistorial(const Lectura& l) {
  if (!l.ok) return;
  JsonDocument doc;
  doc["temperatura"] = round(l.temperatura * 10) / 10.0;
  doc["humedad"] = round(l.humedad * 10) / 10.0;
  doc["calefactor"] = calefactor.encendido();
  doc["nebulizador"] = nebulizador.encendido();
  doc["ts"][".sv"] = "timestamp";
  if (firebase.post(RUTA_HISTORIAL, doc)) Serial.println("[Historial] Punto guardado");
}

// ---------------------------------------------------------------------
void setup() {
  Serial.begin(115200);
  delay(200);
  Serial.println("\n=== Herpy - terrario " TERRARIO_ID " ===");

  calefactor.iniciar();
  nebulizador.iniciar();

  sensor = crearSensor();
  if (!sensor->iniciar()) Serial.printf("[Sensor] %s no encontrado, revisa el cableado\n", sensor->nombre());
  else Serial.printf("[Sensor] %s listo\n", sensor->nombre());

  conectarWiFi();
  firebase.begin(FIREBASE_API_KEY, FIREBASE_DB_URL, DEVICE_EMAIL, DEVICE_PASSWORD);
  ultimoContactoOk = millis();
}

void loop() {
  unsigned long ahora = millis();
  if (ahora - ultimaSincronizacion < INTERVALO_SINCRONIZACION_MS) return;
  ultimaSincronizacion = ahora;

  conectarWiFi();

#if SENSOR_TIPO == SENSOR_SIMULADO
  static_cast<SensorSimulado*>(sensor)->calefactor = calefactor.encendido();
  static_cast<SensorSimulado*>(sensor)->nebulizador = nebulizador.encendido();
#endif
  Lectura l = sensor->leer();

  bool comandosOk = WiFi.status() == WL_CONNECTED && leerComandos();
  if (comandosOk) ultimoContactoOk = ahora;
  bool hayConexion = (ahora - ultimoContactoOk) < SIN_CONEXION_MAX_MS;

  String motivo = aplicarActuadores(l, hayConexion);

  if (l.ok) Serial.printf("T=%.1f°C H=%.1f%% | Cal=%d Neb=%d %s\n", l.temperatura, l.humedad,
                          calefactor.encendido(), nebulizador.encendido(), motivo.c_str());
  else Serial.println("[Sensor] Lectura fallida");

  if (WiFi.status() == WL_CONNECTED) {
    publicar(l, motivo);
    if (ultimoHistorial == 0 || ahora - ultimoHistorial >= INTERVALO_HISTORIAL_MS) {
      ultimoHistorial = ahora;
      guardarHistorial(l);
    }
  }
}
