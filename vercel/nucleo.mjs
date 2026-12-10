// Lógica del intermediario, compartida por Vercel (vercel/api/panel.js) y Cloudflare Pages
// (cloudflare/functions/api/panel.js). Solo usa APIs web estándar para funcionar en ambos.
//
// La app envía {token: <clave de equipo>, accion, datos}. Aquí se comprueba la clave y se reenvía
// la petición al panel con el token real. Así la URL /exec y el token nunca llegan al navegador
// ni a la APK: viven solo en las variables de entorno del servidor.
//
// Variables de entorno:
//   PANEL_URL     URL /exec del panel
//   PANEL_TOKEN   token de la API (crearTokenApi en Apps Script)
//   CLAVE_EQUIPO  clave compartida que escribe el equipo en la app

const ACCIONES = new Set([
  'leer', 'agregar', 'actualizar', 'actualizarVarios', 'comentar', 'agregarPersona', 'quitarPersona',
  'guardarOpciones', 'guardarListas', 'leerAjustes', 'guardarAjustes', 'enviarResumenSemanal',
]);

// Comparación en tiempo constante (sin node:crypto, que no existe en Cloudflare sin flags).
function mismaClave(recibida, real) {
  const a = new TextEncoder().encode(String(recibida ?? ''));
  const b = new TextEncoder().encode(String(real ?? ''));
  if (a.length !== b.length || a.length === 0) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a[i] ^ b[i];
  return d === 0;
}

/**
 * Atiende una petición ya leída. [cuerpo] puede ser objeto o texto JSON.
 * Devuelve siempre {ok, ...}: es el formato que entiende la app (se responde con 200).
 */
export async function atender(cuerpo, env) {
  const { PANEL_URL, PANEL_TOKEN, CLAVE_EQUIPO } = env;
  if (!PANEL_URL || !PANEL_TOKEN || !CLAVE_EQUIPO) {
    return { ok: false, error: 'El servidor no tiene configurado el panel.' };
  }
  if (typeof cuerpo === 'string') {
    try { cuerpo = JSON.parse(cuerpo); } catch { cuerpo = null; }
  }
  if (!cuerpo || typeof cuerpo !== 'object') {
    return { ok: false, error: 'Petición no válida.' };
  }
  if (!mismaClave(cuerpo.token, CLAVE_EQUIPO)) {
    // Pequeña espera para que probar claves a ciegas sea lento.
    await new Promise((r) => setTimeout(r, 800));
    return { ok: false, error: 'Clave de equipo incorrecta.', clave: false };
  }
  if (!ACCIONES.has(cuerpo.accion)) {
    return { ok: false, error: 'Acción no válida.' };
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
    try { return JSON.parse(texto); } catch {
      return { ok: false, error: 'El panel no respondió como se esperaba.' };
    }
  } catch {
    return { ok: false, error: 'No pude conectar con el panel.' };
  }
}
