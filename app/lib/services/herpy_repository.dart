import 'package:firebase_database/firebase_database.dart';

import '../models/especie.dart';
import '../models/estado_actuadores.dart';
import '../models/lectura.dart';
import '../models/terrario.dart';

/// Único punto de la app que habla con Firebase Realtime Database.
///
/// Si algún día cambian de backend (MQTT, API propia...), solo hay que
/// reescribir esta clase; las pantallas no se enteran.
/// La estructura completa de la base está en docs/esquema-datos.md.
class HerpyRepository {
  HerpyRepository({FirebaseDatabase? db})
    : _db = db ?? FirebaseDatabase.instance;

  final FirebaseDatabase _db;

  DatabaseReference _terrario(String id) => _db.ref('terrarios/$id');

  Stream<Terrario?> terrario(String id) => _terrario(id).onValue.map((e) {
    final v = e.snapshot.value;
    return v is Map ? Terrario.fromMap(id, v) : null;
  });

  Stream<Lectura?> lecturaActual(String terrarioId) =>
      _terrario(terrarioId).child('lecturas/actual').onValue.map((e) {
        final v = e.snapshot.value;
        return v is Map ? Lectura.fromMap(v) : null;
      });

  /// Lo que el ESP32 reporta que tiene prendido/apagado.
  Stream<EstadoActuadores> estado(String terrarioId) =>
      _terrario(terrarioId)
          .child('estado')
          .onValue
          .map((e) => EstadoActuadores.fromMap(e.snapshot.value as Map?));

  /// Lo que la app pidió.
  Stream<EstadoActuadores> comandos(String terrarioId) =>
      _terrario(terrarioId)
          .child('comandos')
          .onValue
          .map((e) => EstadoActuadores.fromMap(e.snapshot.value as Map?));

  Stream<Especie?> especie(String especieId) =>
      _db.ref('especies/$especieId').onValue.map((e) {
        final v = e.snapshot.value;
        return v is Map ? Especie.fromMap(especieId, v) : null;
      });

  /// Pide prender o apagar un actuador ("calefactor" o "nebulizador").
  /// El ESP32 lo lee en su siguiente ciclo (~3 s).
  Future<void> enviarComando({
    required String terrarioId,
    required String actuador,
    required bool encendido,
    required String uid,
  }) {
    return _terrario(terrarioId)
        .child('comandos')
        .update({actuador: encendido, 'ts': ServerValue.timestamp, 'por': uid});
  }

  /// Guarda el token de notificaciones push del teléfono para que la
  /// Cloud Function sepa a quién avisar.
  Future<void> registrarTokenPush(String uid, String token) =>
      _db.ref('usuarios/$uid/tokens/$token').set(true);
}
