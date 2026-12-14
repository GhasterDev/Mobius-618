import 'package:flutter_test/flutter_test.dart';
import 'package:herpy/models/especie.dart';
import 'package:herpy/models/lectura.dart';
import 'package:herpy/services/alertas.dart';

void main() {
  const gecko = Especie(
    id: 'gecko-leopardo',
    nombre: 'Gecko leopardo',
    tempMin: 26,
    tempMax: 32,
    humMin: 30,
    humMax: 40,
  );

  Lectura lectura(double t, double h, {bool ok = true}) =>
      Lectura(temperatura: t, humedad: h, sensorOk: ok);

  test('sin alertas dentro de rango', () {
    expect(evaluarLectura(lectura(28, 35), gecko), isEmpty);
  });

  test('temperatura alta y humedad baja', () {
    final tipos = evaluarLectura(lectura(34, 20), gecko).map((a) => a.tipo);
    expect(tipos, [TipoAlerta.tempAlta, TipoAlerta.humBaja]);
  });

  test('temperatura baja y humedad alta', () {
    final tipos = evaluarLectura(lectura(20, 80), gecko).map((a) => a.tipo);
    expect(tipos, [TipoAlerta.tempBaja, TipoAlerta.humAlta]);
  });

  test('falla de sensor tiene prioridad', () {
    final tipos = evaluarLectura(
      lectura(0, 0, ok: false),
      gecko,
    ).map((a) => a.tipo);
    expect(tipos, [TipoAlerta.sensorFalla]);
  });
}
