/// Última lectura que publica el ESP32 en `terrarios/<id>/lecturas/actual`.
class Lectura {
  final double temperatura;
  final double humedad;
  final bool sensorOk;
  final DateTime? fecha;

  const Lectura({
    required this.temperatura,
    required this.humedad,
    required this.sensorOk,
    this.fecha,
  });

  factory Lectura.fromMap(Map<dynamic, dynamic> m) => Lectura(
    temperatura: (m['temperatura'] as num?)?.toDouble() ?? double.nan,
    humedad: (m['humedad'] as num?)?.toDouble() ?? double.nan,
    sensorOk: m['sensorOk'] as bool? ?? false,
    fecha: m['ts'] is num
        ? DateTime.fromMillisecondsSinceEpoch((m['ts'] as num).toInt())
        : null,
  );

  /// El ESP32 publica cada ~3 s. Si la última lectura tiene más de
  /// [limite] de antigüedad, consideramos que el terrario está desconectado.
  bool estaEnLinea({Duration limite = const Duration(seconds: 30)}) =>
      fecha != null && DateTime.now().difference(fecha!) < limite;
}
