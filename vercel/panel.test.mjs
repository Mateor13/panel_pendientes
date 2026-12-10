// Pruebas del intermediario: node --test vercel/panel.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import handler from './api/panel.js';

process.env.PANEL_URL = 'https://panel.falso/exec';
process.env.PANEL_TOKEN = 'token-real-del-panel';
process.env.CLAVE_EQUIPO = 'clave-del-equipo';

function llamar(body, method = 'POST') {
  return new Promise((listo) => {
    const res = {
      headers: {},
      setHeader(k, v) { this.headers[k] = v; },
      status(c) { this.code = c; return this; },
      json(o) { listo({ code: this.code, body: o, headers: this.headers }); },
    };
    handler({ method, body }, res);
  });
}

test('con la clave del equipo reenvía al panel con el token real', async () => {
  let enviado;
  globalThis.fetch = async (url, opciones) => {
    enviado = { url, cuerpo: JSON.parse(opciones.body) };
    return { text: async () => JSON.stringify({ ok: true, resultado: { tareas: [] } }) };
  };
  const r = await llamar({ token: 'clave-del-equipo', accion: 'leer', datos: {} });
  assert.equal(r.body.ok, true);
  assert.equal(enviado.url, 'https://panel.falso/exec');
  assert.equal(enviado.cuerpo.token, 'token-real-del-panel');
  assert.equal(r.headers['Cache-Control'], 'no-store');
});

test('con otra clave no llama al panel', async () => {
  let llamado = false;
  globalThis.fetch = async () => { llamado = true; };
  const r = await llamar({ token: 'otra', accion: 'leer' });
  assert.equal(r.body.ok, false);
  assert.equal(r.body.error, 'Clave de equipo incorrecta.');
  assert.equal(llamado, false);
});

test('acepta el cuerpo como texto (la app lo manda como text/plain)', async () => {
  globalThis.fetch = async () => ({ text: async () => '{"ok":true,"resultado":1}' });
  const r = await llamar(JSON.stringify({ token: 'clave-del-equipo', accion: 'leer' }));
  assert.equal(r.body.resultado, 1);
});

test('rechaza acciones desconocidas y métodos que no son POST', async () => {
  const r = await llamar({ token: 'clave-del-equipo', accion: 'borrarTodo' });
  assert.equal(r.body.error, 'Acción no válida.');
  const g = await llamar(undefined, 'GET');
  assert.equal(g.code, 405);
});

test('el Worker de Cloudflare responde igual', async () => {
  const { default: worker } = await import('../cloudflare/worker.js');
  globalThis.fetch = async () => ({ text: async () => '{"ok":true,"resultado":2}' });
  const env = { PANEL_URL: 'https://panel.falso/exec', PANEL_TOKEN: 't', CLAVE_EQUIPO: 'clave-del-equipo' };
  const pedir = (method, body) => worker.fetch(new Request('https://x/api/panel', { method, body }), env);
  const r = await pedir('POST', JSON.stringify({ token: 'clave-del-equipo', accion: 'leer' }));
  assert.equal((await r.json()).resultado, 2);
  assert.equal(r.headers.get('Cache-Control'), 'no-store');
  assert.equal((await pedir('GET')).status, 405);
});
