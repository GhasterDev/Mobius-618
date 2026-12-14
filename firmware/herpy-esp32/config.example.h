// =====================================================================
//  Herpy - Configuración del firmware
// ---------------------------------------------------------------------
//  1. Copia este archivo como "config.h" en la misma carpeta.
//  2. Llena tus datos (WiFi, Firebase, pines).
//  3. config.h está en .gitignore: NUNCA lo subas a GitHub, trae
//     contraseñas.
// =====================================================================
#pragma once

// ---------------- WiFi ----------------
#define WIFI_SSID       "NombreDeTuRed"
#define WIFI_PASSWORD   "ContrasenaDeTuRed"

// ---------------- Firebase ----------------
// Los sacas de: Consola de Firebase > Configuración del proyecto > General
#define FIREBASE_API_KEY  "AIza..."
// Consola > Realtime Database. Sin "/" al final.
#define FIREBASE_DB_URL   "https://tu-proyecto-default-rtdb.firebaseio.com"
// Cuenta de usuario que crearon para el ESP32 en Authentication
// (ver docs/configuracion-firebase.md)
#define DEVICE_EMAIL      "terrario1@herpy.local"
#define DEVICE_PASSWORD   "una-contrasena-larga"

// Id del terrario en la base de datos (terrarios/<TERRARIO_ID>)
#define TERRARIO_ID       "terrario-1"

// ---------------- Sensor ----------------
// Elige UNO: SENSOR_DHT22, SENSOR_SHT31 o SENSOR_SIMULADO
// SENSOR_SIMULADO sirve para probar todo sin tener el sensor conectado.
#define SENSOR_TIPO       SENSOR_SIMULADO

#define PIN_DHT           4      // Solo DHT22: pin de datos
// SHT31 usa I2C: SDA = GPIO21, SCL = GPIO22 (default del ESP32)
#define SHT31_DIRECCION   0x44

// ---------------- Actuadores (relevadores) ----------------
#define PIN_CALEFACTOR    26
#define PIN_NEBULIZADOR   27
// La mayoría de módulos de relevador baratos se activan con LOW.
// Si tu relevador se prende cuando debería estar apagado, cambia a false.
#define RELE_ACTIVO_EN_BAJO true

// ---------------- Seguridad ----------------
// Si la temperatura llega aquí, el calefactor se apaga SIEMPRE,
// diga lo que diga la app. Ajústalo a la especie.
#define TEMP_CORTE_SEGURIDAD     38.0
// Tiempo máximo que el nebulizador puede estar prendido de corrido.
#define NEBULIZADOR_MAX_MS       (5UL * 60UL * 1000UL)   // 5 minutos
// Si no hay comunicación con Firebase por este tiempo, se apaga todo.
#define SIN_CONEXION_MAX_MS      (60UL * 1000UL)         // 1 minuto

// ---------------- Tiempos ----------------
#define INTERVALO_SINCRONIZACION_MS  3000UL               // lecturas + comandos
#define INTERVALO_HISTORIAL_MS       (5UL * 60UL * 1000UL) // guarda historial cada 5 min
