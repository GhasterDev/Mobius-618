// =====================================================================
//  Sensores de ambiente (temperatura + humedad)
// ---------------------------------------------------------------------
//  Todo el resto del firmware solo conoce la clase SensorAmbiental.
//  Para usar otro sensor (BME280, AHT20, etc.) basta con crear otra
//  clase que herede de SensorAmbiental y agregarla en crearSensor().
//  Es lo mismo que una interfaz en Java.
// =====================================================================
#pragma once
#include <Arduino.h>

#define SENSOR_DHT22    1
#define SENSOR_SHT31    2
#define SENSOR_SIMULADO 3

struct Lectura {
  float temperatura;  // °C
  float humedad;      // % humedad relativa
  bool ok;            // false si el sensor no respondió
};

class SensorAmbiental {
 public:
  virtual ~SensorAmbiental() {}
  virtual bool iniciar() = 0;
  virtual Lectura leer() = 0;
  virtual const char* nombre() = 0;
};

// ---------------------------------------------------------------------
#if SENSOR_TIPO == SENSOR_DHT22
// Librería: "DHT sensor library" de Adafruit
#include <DHT.h>

class SensorDHT22 : public SensorAmbiental {
 public:
  explicit SensorDHT22(uint8_t pin) : dht_(pin, DHT22) {}
  bool iniciar() override { dht_.begin(); return true; }
  Lectura leer() override {
    Lectura l;
    l.temperatura = dht_.readTemperature();
    l.humedad = dht_.readHumidity();
    l.ok = !isnan(l.temperatura) && !isnan(l.humedad);
    return l;
  }
  const char* nombre() override { return "DHT22"; }
 private:
  DHT dht_;
};

// ---------------------------------------------------------------------
#elif SENSOR_TIPO == SENSOR_SHT31
// Librería: "Adafruit SHT31 Library"
#include <Wire.h>
#include <Adafruit_SHT31.h>

class SensorSHT31 : public SensorAmbiental {
 public:
  explicit SensorSHT31(uint8_t direccion) : direccion_(direccion) {}
  bool iniciar() override { Wire.begin(); return sht_.begin(direccion_); }
  Lectura leer() override {
    Lectura l;
    l.temperatura = sht_.readTemperature();
    l.humedad = sht_.readHumidity();
    l.ok = !isnan(l.temperatura) && !isnan(l.humedad);
    return l;
  }
  const char* nombre() override { return "SHT31"; }
 private:
  Adafruit_SHT31 sht_;
  uint8_t direccion_;
};

#endif

// ---------------------------------------------------------------------
// Sensor falso para probar sin hardware. Simula un terrario que se
// calienta cuando el calefactor está prendido y se humedece con el
// nebulizador.
class SensorSimulado : public SensorAmbiental {
 public:
  bool iniciar() override { return true; }
  Lectura leer() override {
    temp_ += (calefactor ? 0.15f : -0.05f) + random(-5, 6) / 100.0f;
    hum_ += (nebulizador ? 1.0f : -0.2f) + random(-10, 11) / 100.0f;
    temp_ = constrain(temp_, 18.0f, 40.0f);
    hum_ = constrain(hum_, 20.0f, 95.0f);
    return {temp_, hum_, true};
  }
  const char* nombre() override { return "Simulado"; }
  // El firmware le avisa al simulador cómo están los actuadores.
  bool calefactor = false;
  bool nebulizador = false;
 private:
  float temp_ = 26.0f;
  float hum_ = 55.0f;
};

// ---------------------------------------------------------------------
inline SensorAmbiental* crearSensor() {
#if SENSOR_TIPO == SENSOR_DHT22
  return new SensorDHT22(PIN_DHT);
#elif SENSOR_TIPO == SENSOR_SHT31
  return new SensorSHT31(SHT31_DIRECCION);
#else
  return new SensorSimulado();
#endif
}
