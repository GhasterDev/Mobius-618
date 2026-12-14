# Esquema de datos (Firebase Realtime Database)

La base es un árbol JSON. Así está organizado y quién escribe cada parte:

```
/
├── especies/{especieId}                 ← app (fase 3: CRUD)
│     nombre, nombreCientifico, tempMin, tempMax, humMin, humMax
│
├── sujetos/{sujetoId}                   ← app
│     nombre, especieId, terrarioId
│     asignaciones/{id}: { terrarioId, desde, hasta? }
│
├── terrarios/{terrarioId}
│     nombre, especieId, sujetoId        ← app
│     modo: "manual" | "automatico"      ← app (fase 2)
│     comandos/                          ← app: lo que el usuario PIDE
│         calefactor: bool, nebulizador: bool, ts, por (uid)
│     lecturas/actual/                   ← ESP32 cada 3 s
│         temperatura, humedad, sensorOk, sensor, ts
│     estado/                            ← ESP32: lo que REALMENTE está prendido
│         calefactor, nebulizador, motivo, ip, ts
│
├── historial/{terrarioId}/{pushId}      ← ESP32 cada 5 min
│     temperatura, humedad, calefactor, nebulizador, ts
│
├── alertas/{terrarioId}/{pushId}        ← Cloud Function
│     tipo, mensaje, lectura, ts
│
└── usuarios/{uid}/tokens/{tokenFCM}: true   ← app (para notificaciones push)
```

`ts` siempre es la hora del **servidor** en milisegundos (`{".sv": "timestamp"}`),
así no dependemos del reloj del ESP32.

## Decisiones importantes

**`comandos` y `estado` están separados.** La app nunca prende un relevador
directamente: escribe lo que quiere en `comandos` y el ESP32 decide. Así el
ESP32 puede negarse por seguridad (temperatura de corte, sensor caído, sin
conexión) y lo explica en `estado/motivo`. La app muestra "Encendiendo…"
mientras `comandos` y `estado` no coinciden.

**Los rangos viven en la especie, no en el terrario.** Un terrario apunta a
una especie; si cambian los rangos de "Gecko leopardo", cambian para todos los
terrarios con geckos. Si en algún momento un terrario necesita rangos propios,
se puede agregar `terrarios/{id}/rangos` que tenga prioridad.

**El historial se guarda por terrario, y el sujeto se resuelve con
`sujetos/{id}/asignaciones`.** Para el reporte de un sujeto se toman sus
asignaciones (`terrarioId`, `desde`, `hasta`) y se consulta
`historial/{terrarioId}` en esos rangos de fechas (`orderByChild('ts')`,
ya indexado en las reglas). Así, si un animal se cambia de terrario, su
historial sigue completo.

## Cómo crece en cada fase

| Fase | Cambios en la base |
|---|---|
| 2 · Automático | El ESP32 lee `modo` y los rangos de su especie; en automático ignora `comandos` y usa histéresis. No hay que mover datos. |
| 3 · CRUD / multi-terrario | La app lista `terrarios/` y edita `especies/`. Cada ESP32 nuevo solo cambia `TERRARIO_ID` en su `config.h`. |
| 4 · Historial / reportes | La app lee `historial/` y `alertas/` por rango de fechas. Si crece mucho, se puede pasar el historial a Firestore o BigQuery sin tocar lo demás. |

Tamaño estimado del historial: 288 puntos por terrario al día ≈ 30 KB/día.
Un mes con 5 terrarios ≈ 4.5 MB, muy por debajo del límite gratuito (1 GB).
