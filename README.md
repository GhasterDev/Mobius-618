# Mobius 618 · Herpy

Terrario automatizado para reptiles: un **ESP32** mide temperatura y humedad,
controla un calefactor y un nebulizador, y la app móvil **Herpy** (Android e
iOS) muestra todo en vivo, avisa cuando algo sale de rango y permite prender o
apagar los actuadores a mano.

Proyecto de la materia *El internet de las cosas* · Equipo Gael, Eros y Charly.

```
 ┌──────────────┐   HTTPS (REST)   ┌──────────────────────┐   SDK Flutter   ┌──────────────┐
 │    ESP32     │ ───────────────► │  Firebase            │ ◄─────────────► │  App Herpy   │
 │ sensor +     │   lecturas,      │  · Realtime Database │   tiempo real   │ Android/iOS  │
 │ relevadores  │ ◄─────────────── │  · Authentication    │                 │              │
 └──────────────┘   comandos       │  · Cloud Messaging   │ ──── push ────► │              │
                                   └──────────────────────┘                 └──────────────┘
```

## Estructura del repo

| Carpeta | Qué hay |
|---|---|
| [`app/`](app/) | App Flutter **Herpy** |
| [`firmware/herpy-esp32/`](firmware/herpy-esp32/) | Sketch de Arduino para el ESP32 |
| [`firebase/`](firebase/) | Reglas de seguridad y datos iniciales de la base |
| [`functions/`](functions/) | Cloud Function para alertas push (opcional) |
| [`docs/`](docs/) | Guías en español |

## Por dónde empezar

1. **[docs/configuracion-firebase.md](docs/configuracion-firebase.md)**: crear el proyecto de Firebase (una sola vez).
2. **[docs/hardware.md](docs/hardware.md)**: conexiones del ESP32 y cómo subir el firmware.
3. **[app/README.md](app/README.md)**: correr la app en Android o iPhone.
4. **[docs/esquema-datos.md](docs/esquema-datos.md)**: cómo están organizados los datos y cómo crecen en las siguientes fases.

> Tip: el firmware trae un **sensor simulado**. Pueden probar la app y Firebase
> completos con solo un ESP32 conectado por USB, sin sensor ni relevadores.

## Plan de trabajo

| Fase | Meta | Contenido |
|---|---|---|
| 1 · MVP | 28 dic | 1 terrario en vivo, alertas, control manual ← **este PR** |
| 2 · Automático | 6 ene | El ESP32 mantiene los rangos solo (modo automático por terrario) |
| 3 · Especies y multi-terrario | 13 ene | CRUD de especies con rangos, varios terrarios |
| 4 · Historial y reportes | 18 ene | Gráficas e informes por sujeto, pulir demo |
