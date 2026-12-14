import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../config.dart';
import 'alertas.dart';
import 'herpy_repository.dart';

/// Maneja dos tipos de avisos:
///
/// 1. Notificaciones LOCALES: la app las genera mientras está abierta o en
///    segundo plano, comparando cada lectura con los rangos. Funcionan sin
///    configurar nada extra.
/// 2. Notificaciones PUSH (FCM): llegan aunque la app esté cerrada. Las manda
///    la Cloud Function de `functions/` (opcional, requiere plan Blaze).
class Notificaciones {
  Notificaciones._();
  static final instancia = Notificaciones._();

  final _local = FlutterLocalNotificationsPlugin();
  final Map<TipoAlerta, DateTime> _ultimoAviso = {};

  static const _canal = AndroidNotificationDetails(
    'alertas_terrario',
    'Alertas del terrario',
    channelDescription: 'Temperatura o humedad fuera de rango',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> iniciar() async {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Muestra una notificación por cada alerta nueva, respetando un
  /// tiempo de espera por tipo para no repetir el mismo aviso cada 3 s.
  Future<void> avisar(List<Alerta> alertas) async {
    final ahora = DateTime.now();
    for (final a in alertas) {
      final ultimo = _ultimoAviso[a.tipo];
      if (ultimo != null && ahora.difference(ultimo) < kEnfriamientoAlertas) {
        continue;
      }
      _ultimoAviso[a.tipo] = ahora;
      await _local.show(
        id: a.tipo.index,
        title: 'Herpy: revisa el terrario',
        body: a.mensaje,
        notificationDetails: const NotificationDetails(
          android: _canal,
          iOS: DarwinNotificationDetails(),
        ),
      );
    }
  }

  /// Pide permiso de push y guarda el token en la base de datos.
  /// Si algo falla (por ejemplo, en el simulador de iOS) no truena la app.
  Future<void> registrarPush(HerpyRepository repo, String uid) async {
    try {
      final fcm = FirebaseMessaging.instance;
      // Usamos el token clásico de FCM porque es el que acepta el Admin SDK
      // de la Cloud Function. La API nueva (register/onRegistered) usa
      // registro por FID; migrar cuando el backend lo soporte.
      // ignore_for_file: deprecated_member_use
      await fcm.requestPermission();
      final token = await fcm.getToken();
      if (token != null) await repo.registrarTokenPush(uid, token);
      fcm.onTokenRefresh.listen((t) => repo.registrarTokenPush(uid, t));
    } catch (_) {
      // Push es opcional en el MVP.
    }
  }
}
