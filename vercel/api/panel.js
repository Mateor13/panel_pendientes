// Intermediario entre la app y el Panel de Pendientes (Apps Script).
//
// La app envía {token: <clave de equipo>, accion, datos}. Aquí se comprueba la clave y se reenvía
// la petición al panel con el token real. Así la URL /exec y el token nunca llegan al navegador
// ni a la APK: viven solo en las variables de entorno de Vercel.
//
// Variables de entorno (Vercel → Settings → Environment Variables):
//   PANEL_URL     URL /exec del panel
//   PANEL_TOKEN   token de la API (crearTokenApi en Apps Script)
//   CLAVE_EQUIPO  clave compartida que escribe el equipo en la app
import { timingSafeEqual } from 'node:crypto';

const ACCIONES = new Set([
  'leer', 'agregar', 'actualizar', 'actualizarVarios', 'comentar', 'agregarPersona', 'quitarPersona',
  'guardarOpciones', 'guardarListas', 'leerAjustes', 'guardarAjustes', 'enviarResumenSemanal',
]);

function mismaClave(recibida, real) {
  const a = Buffer.from(String(recibida ?? ''));
  const b = Buffer.from(String(real ?? ''));
  return a.length === b.length && a.length > 0 && timingSafeEqual(a, b);
}

function responder(res, cuerpo) {
  // Siempre 200 con {ok, error}: es el formato que ya entiende la app.
  res.setHeader('Cache-Control', 'no-store');
  res.status(200).json(cuerpo);
}

export default async function handler(req, res) {
  if (req.method !== 'POST') {
    res.setHeader('Allow', 'POST');
    return res.status(405).json({ ok: false, error: 'Usa POST.' });
  }
  const { PANEL_URL, PANEL_TOKEN, CLAVE_EQUIPO } = process.env;
  if (!PANEL_URL || !PANEL_TOKEN || !CLAVE_EQUIPO) {
    return responder(res, { ok: false, error: 'El servidor no tiene configurado el panel.' });
  }

  let cuerpo = req.body;
  if (typeof cuerpo === 'string') {
    try { cuerpo = JSON.parse(cuerpo); } catch { cuerpo = null; }
  }
  if (!cuerpo || typeof cuerpo !== 'object') {
    return responder(res, { ok: false, error: 'Petición no válida.' });
  }

  if (!mismaClave(cuerpo.token, CLAVE_EQUIPO)) {
    // Pequeña espera para que probar claves a ciegas sea lento.
    await new Promise((r) => setTimeout(r, 800));
    return responder(res, { ok: false, error: 'Clave de equipo incorrecta.', clave: false });
  }
  if (!ACCIONES.has(cuerpo.accion)) {
    return responder(res, { ok: false, error: 'Acción no válida.' });
  }

  try {
    // Apps Script responde al POST con una redirección; fetch la sigue (como GET) y trae el JSON.
    const r = await fetch(PANEL_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'text/plain;charset=utf-8' },
      body: JSON.stringify({ token: PANEL_TOKEN, accion: cuerpo.accion, datos: cuerpo.datos ?? {} }),
      redirect: 'follow',
    });
    const texto = await r.text();
    let datos;
    try { datos = JSON.parse(texto); } catch {
      return responder(res, { ok: false, error: 'El panel no respondió como se esperaba.' });
    }
    return responder(res, datos);
  } catch {
    return responder(res, { ok: false, error: 'No pude conectar con el panel.' });
  }
}
