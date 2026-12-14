/// Configuración general de la app.
///
/// En el MVP la app muestra un solo terrario. En la fase 3 (multi-terrario)
/// esto se reemplaza por una lista que se lee de `terrarios/`.
const String kTerrarioId = 'terrario-1';

/// Tiempo mínimo entre dos notificaciones locales del mismo tipo,
/// para no llenar el teléfono de avisos.
const Duration kEnfriamientoAlertas = Duration(minutes: 10);
