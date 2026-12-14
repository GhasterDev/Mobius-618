/// Rangos ideales de una especie (`especies/<id>`).
/// En la fase 3 esto se edita desde la app (CRUD de especies).
class Especie {
  final String id;
  final String nombre;
  final String? nombreCientifico;
  final double tempMin;
  final double tempMax;
  final double humMin;
  final double humMax;

  const Especie({
    required this.id,
    required this.nombre,
    this.nombreCientifico,
    required this.tempMin,
    required this.tempMax,
    required this.humMin,
    required this.humMax,
  });

  factory Especie.fromMap(String id, Map<dynamic, dynamic> m) => Especie(
    id: id,
    nombre: m['nombre'] as String? ?? id,
    nombreCientifico: m['nombreCientifico'] as String?,
    tempMin: (m['tempMin'] as num).toDouble(),
    tempMax: (m['tempMax'] as num).toDouble(),
    humMin: (m['humMin'] as num).toDouble(),
    humMax: (m['humMax'] as num).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    'nombre': nombre,
    if (nombreCientifico != null) 'nombreCientifico': nombreCientifico,
    'tempMin': tempMin,
    'tempMax': tempMax,
    'humMin': humMin,
    'humMax': humMax,
  };
}
