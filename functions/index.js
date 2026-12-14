// =====================================================================
//  Herpy - Alertas push (Firebase Cloud Functions)
// ---------------------------------------------------------------------
//  OPCIONAL en el MVP. Requiere el plan Blaze de Firebase (pide tarjeta,
//  pero el uso de un proyecto escolar cabe en la capa gratuita).
//  Sin esto, la app igual avisa con notificaciones locales mientras
//  está abierta o en segundo plano.
//
//  Cada vez que el ESP32 publica una lectura, esta función la compara con
//  los rangos de la especie del terrario y, si sale de rango, manda una
//  notificación push a todos los usuarios registrados. Para no saturar,
//  espera ENFRIAMIENTO_MS entre avisos del mismo tipo.
// =====================================================================
const { onValueWritten } = require("firebase-functions/v2/database");
const { setGlobalOptions } = require("firebase-functions/v2");
const admin = require("firebase-admin");

admin.initializeApp();
setGlobalOptions({ region: "us-central1", maxInstances: 2 });

const ENFRIAMIENTO_MS = 10 * 60 * 1000; // 10 minutos

function evaluar(lectura, especie) {
  if (!lectura.sensorOk) return [{ tipo: "sensorFalla", msg: "El sensor no está respondiendo" }];
  const a = [];
  const t = lectura.temperatura;
  const h = lectura.humedad;
  if (t < especie.tempMin) a.push({ tipo: "tempBaja", msg: `Temperatura baja: ${t} °C (mín. ${especie.tempMin} °C)` });
  else if (t > especie.tempMax) a.push({ tipo: "tempAlta", msg: `Temperatura alta: ${t} °C (máx. ${especie.tempMax} °C)` });
  if (h < especie.humMin) a.push({ tipo: "humBaja", msg: `Humedad baja: ${h} % (mín. ${especie.humMin} %)` });
  else if (h > especie.humMax) a.push({ tipo: "humAlta", msg: `Humedad alta: ${h} % (máx. ${especie.humMax} %)` });
  return a;
}

exports.alertaFueraDeRango = onValueWritten(
  "/terrarios/{terrarioId}/lecturas/actual",
  async (event) => {
    const lectura = event.data.after.val();
    if (!lectura) return;
    const { terrarioId } = event.params;
    const db = admin.database();

    const especieId = (await db.ref(`terrarios/${terrarioId}/especieId`).get()).val();
    if (!especieId) return;
    const especie = (await db.ref(`especies/${especieId}`).get()).val();
    if (!especie) return;

    const alertas = evaluar(lectura, especie);
    if (alertas.length === 0) return;

    const ahora = Date.now();
    const ultimasRef = db.ref(`alertas/${terrarioId}/_ultimas`);
    const ultimas = (await ultimasRef.get()).val() || {};
    const nuevas = alertas.filter((a) => !ultimas[a.tipo] || ahora - ultimas[a.tipo] > ENFRIAMIENTO_MS);
    if (nuevas.length === 0) return;

    // Registrar en historial de alertas (útil para los reportes de la fase 4)
    const updates = {};
    for (const a of nuevas) {
      updates[`_ultimas/${a.tipo}`] = ahora;
      updates[db.ref().push().key] = { tipo: a.tipo, mensaje: a.msg, lectura, ts: ahora };
    }
    await db.ref(`alertas/${terrarioId}`).update(updates);

    // Juntar los tokens de todos los usuarios
    const usuarios = (await db.ref("usuarios").get()).val() || {};
    const tokens = Object.values(usuarios).flatMap((u) => Object.keys(u.tokens || {}));
    if (tokens.length === 0) return;

    const resp = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: "Herpy: revisa el terrario",
        body: nuevas.map((a) => a.msg).join("\n"),
      },
      data: { terrarioId },
      android: { priority: "high" },
    });

    // Limpiar tokens que ya no sirven (app desinstalada, etc.)
    const borrar = {};
    resp.responses.forEach((r, i) => {
      const code = r.error && r.error.code;
      if (code === "messaging/registration-token-not-registered" || code === "messaging/invalid-argument") {
        for (const [uid, u] of Object.entries(usuarios)) {
          if (u.tokens && u.tokens[tokens[i]]) borrar[`usuarios/${uid}/tokens/${tokens[i]}`] = null;
        }
      }
    });
    if (Object.keys(borrar).length) await db.ref().update(borrar);
  }
);
