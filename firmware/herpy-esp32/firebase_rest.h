// =====================================================================
//  Cliente mínimo de Firebase por REST (HTTPS + JSON)
// ---------------------------------------------------------------------
//  Usamos la API REST en lugar de una librería de Firebase porque:
//   - Es fácil de entender: son peticiones HTTP normales (GET, PATCH, POST).
//   - Las librerías de Firebase para ESP32 cambian de API seguido.
//
//  Flujo:
//   1. Inicia sesión con correo/contraseña (Firebase Authentication)
//      y obtiene un idToken que dura 1 hora.
//   2. Cada petición a la base de datos lleva ?auth=<idToken>.
//   3. Antes de que caduque, lo renueva con el refreshToken.
// =====================================================================
#pragma once
#include <Arduino.h>
#include <ArduinoJson.h>
#include <HTTPClient.h>
#include <WiFiClientSecure.h>

class FirebaseRest {
 public:
  void begin(const char* apiKey, const char* dbUrl, const char* email, const char* password) {
    apiKey_ = apiKey;
    dbUrl_ = dbUrl;
    email_ = email;
    password_ = password;
    // NOTA: setInsecure() cifra la conexión pero no valida el certificado
    // del servidor. Es aceptable para el proyecto escolar; para producción
    // habría que cargar el certificado raíz de Google.
    cliente_.setInsecure();
  }

  // Se asegura de tener un token válido. Llamar antes de cada ciclo.
  bool asegurarSesion() {
    if (idToken_.length() > 0 && millis() - obtenidoMs_ < duracionMs_) return true;
    if (refreshToken_.length() > 0 && renovar()) return true;
    return iniciarSesion();
  }

  // PATCH: actualiza solo los campos enviados. Permite rutas múltiples,
  // p. ej. {"lecturas/actual": {...}, "estado": {...}}
  bool patch(const String& ruta, JsonDocument& datos) { return enviar("PATCH", ruta, datos, nullptr); }

  // POST: agrega un hijo con id automático (útil para historial).
  bool post(const String& ruta, JsonDocument& datos) { return enviar("POST", ruta, datos, nullptr); }

  // GET: lee un nodo completo.
  bool get(const String& ruta, JsonDocument& salida) {
    JsonDocument vacio;
    return enviar("GET", ruta, vacio, &salida);
  }

  const String& ultimoError() const { return error_; }

 private:
  bool iniciarSesion() {
    JsonDocument cuerpo;
    cuerpo["email"] = email_;
    cuerpo["password"] = password_;
    cuerpo["returnSecureToken"] = true;
    String json;
    serializeJson(cuerpo, json);

    String url = String("https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=") + apiKey_;
    JsonDocument resp;
    if (!peticion("POST", url, json, "application/json", &resp)) return false;
    idToken_ = resp["idToken"].as<String>();
    refreshToken_ = resp["refreshToken"].as<String>();
    programarExpiracion(resp["expiresIn"].as<String>());
    Serial.println("[Firebase] Sesión iniciada");
    return idToken_.length() > 0;
  }

  bool renovar() {
    String url = String("https://securetoken.googleapis.com/v1/token?key=") + apiKey_;
    String form = "grant_type=refresh_token&refresh_token=" + refreshToken_;
    JsonDocument resp;
    if (!peticion("POST", url, form, "application/x-www-form-urlencoded", &resp)) {
      refreshToken_ = "";
      return false;
    }
    idToken_ = resp["id_token"].as<String>();
    refreshToken_ = resp["refresh_token"].as<String>();
    programarExpiracion(resp["expires_in"].as<String>());
    Serial.println("[Firebase] Token renovado");
    return true;
  }

  void programarExpiracion(const String& segundos) {
    long s = segundos.toInt();
    if (s <= 0) s = 3600;
    // Renovamos 5 minutos antes de que caduque. Se guarda como
    // "inicio + duración" para que funcione aunque millis() se desborde.
    obtenidoMs_ = millis();
    duracionMs_ = (unsigned long)(s - 300) * 1000UL;
  }

  bool enviar(const char* metodo, const String& ruta, JsonDocument& datos, JsonDocument* salida) {
    if (!asegurarSesion()) return false;
    String url = dbUrl_ + "/" + ruta + ".json?auth=" + idToken_;
    String json;
    if (strcmp(metodo, "GET") != 0) serializeJson(datos, json);
    bool ok = peticion(metodo, url, json, "application/json", salida);
    if (!ok && error_.startsWith("HTTP 401")) idToken_ = "";  // forzar nuevo login
    return ok;
  }

  bool peticion(const char* metodo, const String& url, const String& cuerpo,
                const char* tipo, JsonDocument* salida) {
    HTTPClient http;
    http.setTimeout(8000);
    if (!http.begin(cliente_, url)) {
      error_ = "No se pudo abrir la conexión";
      return false;
    }
    http.addHeader("Content-Type", tipo);
    int codigo = http.sendRequest(metodo, cuerpo);
    String respuesta = http.getString();
    http.end();

    if (codigo < 200 || codigo >= 300) {
      error_ = "HTTP " + String(codigo) + ": " + respuesta.substring(0, 120);
      Serial.println("[Firebase] Error " + error_);
      return false;
    }
    if (salida != nullptr) {
      DeserializationError e = deserializeJson(*salida, respuesta);
      if (e) {
        error_ = String("JSON inválido: ") + e.c_str();
        return false;
      }
    }
    error_ = "";
    return true;
  }

  WiFiClientSecure cliente_;
  String apiKey_, dbUrl_, email_, password_;
  String idToken_, refreshToken_;
  unsigned long obtenidoMs_ = 0;
  unsigned long duracionMs_ = 0;
  String error_;
};
