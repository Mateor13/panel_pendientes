// Intermediario en Cloudflare (POST /api/panel). La lógica está en vercel/nucleo.mjs, compartida con
// Vercel; wrangler la empaqueta al desplegar. Secretos: `npx wrangler secret put NOMBRE` (desde cloudflare/).
import { atender } from '../vercel/nucleo.mjs';

export default {
  async fetch(request, env) {
    if (new URL(request.url).pathname !== '/api/panel') {
      return env.ASSETS.fetch(request);
    }
    if (request.method !== 'POST') {
      return Response.json({ ok: false, error: 'Usa POST.' }, { status: 405, headers: { Allow: 'POST' } });
    }
    const datos = await atender(await request.text(), env);
    return Response.json(datos, { headers: { 'Cache-Control': 'no-store' } });
  },
};
