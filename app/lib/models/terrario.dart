/// Datos generales de un terrario (`terrarios/<id>`).
class Terrario {
  final String id;
  final String nombre;
  final String? especieId;
  final String? sujetoId;

  /// "manual" o "automatico". En el MVP solo se usa "manual";
  /// el modo automático llega en la fase 2.
  final String modo;

  const Terrario({
    required this.id,
    required this.nombre,
    this.especieId,
    this.sujetoId,
    this.modo = 'manual',
  });

  factory Terrario.fromMap(String id, Map<dynamic, dynamic> m) => Terrario(
    id: id,
    nombre: m['nombre'] as String? ?? id,
    especieId: m['especieId'] as String?,
    sujetoId: m['sujetoId'] as String?,
    modo: m['modo'] as String? ?? 'manual',
  );
}
