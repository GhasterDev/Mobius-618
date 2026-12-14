/// Estado de los actuadores.
///
/// Se usa para dos nodos distintos:
/// - `comandos`: lo que la app PIDE (lo escribe la app).
/// - `estado`:   lo que el ESP32 REPORTA que hizo (lo escribe el ESP32).
///
/// Pueden no coincidir: por ejemplo, si la temperatura pasa del corte de
/// seguridad, el ESP32 apaga el calefactor aunque la app lo pida prendido,
/// y lo explica en [motivo].
class EstadoActuadores {
  final bool calefactor;
  final bool nebulizador;
  final String? motivo;
  final DateTime? fecha;

  const EstadoActuadores({
    this.calefactor = false,
    this.nebulizador = false,
    this.motivo,
    this.fecha,
  });

  factory EstadoActuadores.fromMap(Map<dynamic, dynamic>? m) {
    if (m == null) return const EstadoActuadores();
    return EstadoActuadores(
      calefactor: m['calefactor'] as bool? ?? false,
      nebulizador: m['nebulizador'] as bool? ?? false,
      motivo: m['motivo'] as String?,
      fecha: m['ts'] is num
          ? DateTime.fromMillisecondsSinceEpoch((m['ts'] as num).toInt())
          : null,
    );
  }
}
