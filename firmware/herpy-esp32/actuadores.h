// =====================================================================
//  Actuadores: calefactor y nebulizador, cada uno en un relevador.
// =====================================================================
#pragma once
#include <Arduino.h>

class Actuador {
 public:
  Actuador(uint8_t pin, bool activoEnBajo) : pin_(pin), activoEnBajo_(activoEnBajo) {}

  void iniciar() {
    pinMode(pin_, OUTPUT);
    aplicar(false);  // Al arrancar, todo apagado
  }

  void encender(bool valor) {
    if (valor && !encendido_) desdeMs_ = millis();
    aplicar(valor);
  }

  bool encendido() const { return encendido_; }

  // Cuánto tiempo lleva prendido de corrido (0 si está apagado)
  unsigned long msEncendido() const { return encendido_ ? millis() - desdeMs_ : 0; }

 private:
  void aplicar(bool valor) {
    encendido_ = valor;
    bool nivel = activoEnBajo_ ? !valor : valor;
    digitalWrite(pin_, nivel ? HIGH : LOW);
  }

  uint8_t pin_;
  bool activoEnBajo_;
  bool encendido_ = false;
  unsigned long desdeMs_ = 0;
};
