// Pruebas de code.gs sin Google: se carga el script con una hoja de cálculo simulada en memoria.
//   node --test app-script/api.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const codigo = readFileSync(new URL('./code.gs', import.meta.url), 'utf8');

const COLUMNAS = ['id', 'tarea', 'estado', 'prioridad', 'responsables', 'locales', 'fecha', 'hora', 'horaFin', 'inicio',
  'repite', 'notas', 'etiquetas', 'checklist', 'bloqueo', 'creado', 'actualizado', 'avisos'];

/** Una fila de PENDIENTES a partir de los campos que interesan (el resto vacío). */
function fila(campos, columnas = COLUMNAS) {
  return columnas.map((c) => campos[c] ?? '');
}

/** Hoja simulada: una matriz de celdas. Cuenta las llamadas para ver cuánto trabaja cada acción. */
function crearHoja(nombre, filas, llamadas) {
  const datos = filas.map((f) => [...f]);
  const hoja = {
    datos,
    getName: () => nombre,
    getLastRow: () => {
      for (let i = datos.length - 1; i >= 0; i--) if (datos[i].some((c) => c !== '' && c != null)) return i + 1;
      return 0;
    },
    getLastColumn: () => Math.max(0, ...datos.map((f) => f.length)),
    getMaxRows: () => Math.max(datos.length, 50),
    getMaxColumns: () => Math.max(0, ...datos.map((f) => f.length)),
    insertColumnsAfter: () => {},
    insertRowsAfter: () => {},
    setFrozenRows: () => {},
    deleteColumn: (c) => datos.forEach((f) => f.splice(c - 1, 1)),
    getRange(r, c, nr = 1, nc = 1) {
      llamadas.n++;
      const celda = (i, j) => {
        while (datos.length < r + i) datos.push([]);
        return datos[r - 1 + i][c - 1 + j];
      };
      const poner = (i, j, v) => {
        while (datos.length < r + i) datos.push([]);
        datos[r - 1 + i][c - 1 + j] = v;
      };
      const matriz = (fn) => Array.from({ length: nr }, (_, i) => Array.from({ length: nc }, (_, j) => fn(i, j)));
      const rango = {
        getValues: () => matriz((i, j) => celda(i, j) ?? ''),
        setValues: (v) => { v.forEach((f, i) => f.forEach((x, j) => poner(i, j, x))); return rango; },
        setNumberFormat: () => rango,
        setFontWeight: () => rango,
      };
      return rango;
    },
  };
  return hoja;
}

/**
 * Panel simulado. Por defecto, PENDIENTES ya en el formato actual con un pendiente; con `hojas` se cambia
 * lo que hay (p. ej. el formato anterior con la columna "hoja") y con `props` las propiedades del script.
 */
function cargar({ hojas: iniciales, props: propsIniciales } = {}) {
  const llamadas = { n: 0 };
  let uuid = 0;
  const correos = [];
  const props = { panel_api_token_v1: 'tok', panel_esquema: '3', ...propsIniciales };
  const hojas = {};
  const definicion = iniciales ?? {
    PENDIENTES: [COLUMNAS, fila({
      id: 'p1', tarea: 'Pagar luz', estado: 'En curso', prioridad: 'Medio', responsables: 'Mateo', locales: 'IDV',
      fecha: '2026-12-02', notas: 'Nota vieja', creado: '2026-11-01T09:00', actualizado: '2026-11-25T10:00',
    })],
    COMENTARIOS: [['id', 'tareaId', 'autor', 'fecha', 'texto']],
    HISTORIAL: [['tareaId', 'usuario', 'fecha', 'texto']],
  };
  for (const [n, f] of Object.entries(definicion)) hojas[n] = crearHoja(n, f, llamadas);
  const libro = {
    getSheetByName: (n) => hojas[n] ?? null,
    insertSheet: (n) => (hojas[n] = crearHoja(n, [], llamadas)),
    getSpreadsheetTimeZone: () => 'America/Guayaquil',
  };
  const g = {
    SpreadsheetApp: { getActiveSpreadsheet: () => libro, flush: () => {} },
    PropertiesService: { getScriptProperties: () => ({ getProperty: (k) => props[k] ?? null, setProperty: (k, v) => { props[k] = v; } }) },
    LockService: { getDocumentLock: () => ({ tryLock: () => true, releaseLock: () => {} }) },
    Utilities: {
      getUuid: () => `${(++uuid).toString(16).padStart(8, '0')}-0000-4000-8000-000000000000`,
      formatDate: () => '2026-11-30T10:00',
    },
    Session: { getScriptTimeZone: () => 'America/Guayaquil' },
    ScriptApp: { WeekDay: {}, getProjectTriggers: () => [] },
    MailApp: { sendEmail: (m) => correos.push(m) },
    ContentService: { createTextOutput: (t) => ({ setMimeType: () => JSON.parse(t) }), MimeType: { JSON: 'json' } },
  };
  const api = new Function(...Object.keys(g), `${codigo}\nreturn { doPost };`)(...Object.values(g));
  const post = (accion, datos) => {
    const r = api.doPost({ postData: { contents: JSON.stringify({ token: 'tok', accion, datos }) } });
    if (!r.ok) throw new Error(r.error);
    return r.resultado;
  };
  return { post, hojas, llamadas, props, correos };
}

test('agregar devuelve el pendiente creado, igual que lo mandaría "leer"', () => {
  const { post, hojas } = cargar();
  const r = post('agregar', {
    tarea: 'Comprar luces', responsables: ['Mateo'], estado: 'No iniciada', prioridad: 'Alta', locales: ['IDV', 'AQUA'],
    fecha: '2026-12-05', hora: '09:30', notas: 'Dos cajas', checklist: [{ t: 'Cotizar', ok: false }], etiquetas: ['compras'], actor: 'Mateo',
  });
  assert.equal(r.pendiente.tarea, 'Comprar luces');
  assert.equal(r.pendiente.fecha, '2026-12-05');
  assert.equal(r.pendiente.local, 'IDV, AQUA');
  assert.ok(!('hoja' in r.pendiente));
  assert.deepEqual(r.pendiente, post('leer', {}).tareas.find((t) => t.tarea === 'Comprar luces'));
  assert.deepEqual(hojas.HISTORIAL.datos.at(-1), [r.id, 'Mateo', '2026-11-30T10:00', 'Creó el pendiente']);
});

test('no deja crear dos pendientes con el mismo nombre (sin importar mayúsculas)', () => {
  const { post } = cargar();
  assert.throws(() => post('agregar', { tarea: 'pagar LUZ', responsables: ['Joss'] }), /Ya existe/);
});

test('actualizar devuelve la tarea como quedó, también al renombrar', () => {
  const { post } = cargar();
  const r = post('actualizar', {
    original: 'Pagar luz', actor: 'Mateo',
    cambios: { tarea: 'Pagar la luz', notas: 'Línea 1\nLínea 2', hora: '08:00', etiquetas: ['casa'], estado: 'Completada' },
  });
  assert.equal(r.pendiente.tarea, 'Pagar la luz');
  assert.equal(r.pendiente.notas, 'Línea 1\nLínea 2');
  assert.equal(r.pendiente.estado, 'Completada');
  assert.equal(r.pendiente.ultimoCambio, '2026-11-30');
  const leido = post('leer', {}).tareas;
  assert.equal(leido.length, 1);
  assert.deepEqual(r.pendiente, leido[0]);
});

test('renombrar conserva checklist, etiquetas y comentarios (van por id)', () => {
  const { post } = cargar();
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { checklist: [{ t: 'Factura', ok: true }], etiquetas: ['casa'] } });
  post('comentar', { tarea: 'Pagar luz', autor: 'Joss', texto: 'Ya llegó la factura' });
  const r = post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { tarea: 'Luz de diciembre' } });
  assert.deepEqual(r.pendiente.checklist, [{ t: 'Factura', ok: true }]);
  assert.deepEqual(r.pendiente.etiquetas, ['casa']);
  assert.equal(r.pendiente.comentarios.length, 1);
});

test('comentar devuelve el comentario y la tarea con él', () => {
  const { post } = cargar();
  const r = post('comentar', { tarea: 'Pagar luz', autor: 'Joss', texto: 'Ya llegó la factura' });
  assert.equal(r.t, 'Ya llegó la factura');
  assert.equal(r.pendiente.comentarios.at(-1).t, 'Ya llegó la factura');
});

test('actualizarVarios aplica cada cambio y sigue aunque uno falle', () => {
  const { post } = cargar();
  post('agregar', { tarea: 'Otra', responsables: ['Mateo'], actor: 'Mateo' });
  const r = post('actualizarVarios', {
    actor: 'Mateo',
    lista: [
      { original: 'Pagar luz', cambios: { prioridad: 'Alta' } },
      { original: 'No existe', cambios: { prioridad: 'Alta' } },
      { original: 'Otra', cambios: { prioridad: 'Alta' } },
    ],
  });
  assert.deepEqual(r.resultados.map((x) => x.ok), [true, false, true]);
  assert.match(r.resultados[1].error, /No encontré/);
});

test('una edición simple hace pocas llamadas a la hoja', () => {
  const { post, llamadas } = cargar();
  llamadas.n = 0;
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { prioridad: 'Alta' } });
  // leer PENDIENTES, escribir su fila, anotar en HISTORIAL y leer sus comentarios para responder.
  assert.ok(llamadas.n <= 4, `hizo ${llamadas.n} llamadas`);
});

test('completar una tarea que se repite la reprograma y reinicia su checklist', () => {
  const { post } = cargar();
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { repite: 'mensual', checklist: [{ t: 'Factura', ok: true }] } });
  const r = post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { estado: 'Completada' } });
  assert.equal(r.pendiente.estado, 'No iniciada');
  assert.ok(r.reprogramada > '2026-12-02');
  assert.deepEqual(r.pendiente.checklist, [{ t: 'Factura', ok: false }]);
});

test('el bloqueo se va al desbloquear', () => {
  const { post } = cargar();
  let r = post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { estado: 'Bloqueada', bloqueo: { m: 'Falta factura', q: 'Joss' } } });
  assert.deepEqual(r.pendiente.bloqueo, { m: 'Falta factura', q: 'Joss', d: '' });
  r = post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { estado: 'En curso' } });
  assert.equal(r.pendiente.bloqueo, null);
});

test('texto que empieza con = se guarda como texto y se lee igual', () => {
  const { post, hojas } = cargar();
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { notas: '=SUMA(1)' } });
  assert.equal(hojas.PENDIENTES.datos[1][COLUMNAS.indexOf('notas')], "'=SUMA(1)");
  assert.equal(post('leer', {}).tareas[0].notas, '=SUMA(1)');
});

// ---------- Opciones ----------

test('las listas empiezan con las iniciales y se editan completas', () => {
  const { post } = cargar();
  const leido = post('leer', {});
  assert.deepEqual(leido.listas.prioridades, ['Alta', 'Medio', 'Bajo', 'Próximo año']);
  assert.deepEqual(leido.protegidas, ['No iniciada', 'Bloqueada', 'Completada']);
  assert.deepEqual(leido.config, { todas: leido.listas }); // para las apps 1.4.1 y anteriores
  const r = post('guardarListas', {
    estados: ['No iniciada', 'En revisión', 'Bloqueada', 'Completada'], prioridades: ['Urgente', 'Alta'], locales: ['IDV'],
  });
  assert.deepEqual(r.listas.prioridades, ['Urgente', 'Alta']);
  assert.deepEqual(post('leer', {}).listas.estados, ['No iniciada', 'En revisión', 'Bloqueada', 'Completada']);
});

test('renombrar una opción la cambia también en los pendientes (incluido AGENDADO → Agendado)', () => {
  const { post, hojas } = cargar();
  hojas.PENDIENTES.datos[1][COLUMNAS.indexOf('estado')] = 'AGENDADO';
  hojas.PENDIENTES.datos[1][COLUMNAS.indexOf('locales')] = 'IDV, AQUA';
  const estados = post('leer', {}).listas.estados.map((e) => (e === 'AGENDADO' ? 'Agendado' : e));
  const r = post('guardarListas', {
    estados, prioridades: ['Alta', 'Media', 'Bajo'], locales: ['Ilustre', 'AQUA'],
    renombrar: [
      { tipo: 'estados', de: 'AGENDADO', a: 'Agendado' },
      { tipo: 'prioridades', de: 'Medio', a: 'Media' },
      { tipo: 'locales', de: 'IDV', a: 'Ilustre' },
    ],
  });
  assert.equal(r.pendientesCambiados, 1);
  const t = post('leer', {}).tareas[0];
  assert.equal(t.estado, 'Agendado');
  assert.equal(t.prioridad, 'Media');
  assert.equal(t.local, 'Ilustre, AQUA');
});

test('los estados que usa el panel no se pueden quitar ni renombrar', () => {
  const { post } = cargar();
  const base = { prioridades: ['Alta'], locales: ['IDV'] };
  assert.throws(() => post('guardarListas', { ...base, estados: ['No iniciada', 'Bloqueada'] }), /Completada/);
  assert.throws(() => post('guardarListas', {
    ...base, estados: ['No iniciada', 'Bloqueada', 'Hecha'], renombrar: [{ tipo: 'estados', de: 'Completada', a: 'Hecha' }],
  }), /no se puede renombrar/);
  assert.throws(() => post('guardarListas', { ...base, estados: ['No iniciada', 'Bloqueada', 'Completada'], locales: [] }), /al menos una/);
  assert.throws(() => post('guardarListas', { ...base, estados: ['No iniciada', 'Bloqueada', 'Completada'], locales: ['A, B'] }), /comas/);
});

// ---------- Sin pestañas ----------

test('pasa al formato sin "hoja": quita la columna y da sus pendientes a la persona de esa pestaña', () => {
  const anteriores = [...COLUMNAS.slice(0, 15), 'hoja', ...COLUMNAS.slice(15)];
  const { post, hojas, props } = cargar({
    props: { panel_esquema: null },
    hojas: {
      PENDIENTES: [
        anteriores,
        fila({ id: 'a', tarea: 'Sin responsable', estado: 'No iniciada', hoja: 'JOSS' }, anteriores),
        fila({ id: 'b', tarea: 'De afuera', estado: 'En curso', responsables: 'Yordy Ortega', hoja: 'MATEO' }, anteriores),
        fila({ id: 'c', tarea: 'Del equipo', estado: 'En curso', responsables: 'Mateo, Joss', hoja: 'EQUIPO DINAMITA' }, anteriores),
        fila({ id: 'd', tarea: 'Sin dueño claro', estado: 'En curso', hoja: 'OTRA' }, anteriores),
      ],
    },
  });
  const { tareas } = post('leer', {});
  const de = (n) => tareas.find((t) => t.tarea === n);
  assert.deepEqual(de('Sin responsable').responsables, ['Joss']);
  assert.deepEqual(de('De afuera').responsables, ['Yordy Ortega', 'Mateo']);
  assert.deepEqual(de('Del equipo').responsables, ['Mateo', 'Joss']); // ya tenía personal: no cambia
  assert.deepEqual(de('Sin dueño claro').responsables, []); // pestaña sin dueño conocido
  assert.ok(tareas.every((t) => !('hoja' in t)));
  assert.deepEqual(hojas.PENDIENTES.datos[0], COLUMNAS);
  assert.equal(props.panel_esquema, '3');
  // Se crean las pestañas que falten y no se repite.
  assert.ok(hojas.COMENTARIOS && hojas.HISTORIAL);
  hojas.PENDIENTES.datos[1][COLUMNAS.indexOf('responsables')] = '';
  post('leer', {});
  assert.equal(hojas.PENDIENTES.datos[1][COLUMNAS.indexOf('responsables')], '');
});

test('sin datos (instalación nueva) crea las pestañas vacías', () => {
  const { post, hojas } = cargar({ hojas: {}, props: { panel_esquema: null } });
  assert.deepEqual(post('leer', {}).tareas, []);
  assert.deepEqual(hojas.PENDIENTES.datos[0], COLUMNAS);
  post('agregar', { tarea: 'Primera', responsables: ['Mateo'] });
  assert.equal(post('leer', {}).tareas.length, 1);
});

test('agregar persona ya no crea pestañas; el resumen manda lo sin personal a todos', () => {
  const { post, hojas, correos } = cargar();
  post('agregarPersona', { nombre: 'Ana', correo: 'ana@x.com' });
  assert.deepEqual(Object.keys(hojas).sort(), ['COMENTARIOS', 'HISTORIAL', 'PENDIENTES']);
  post('agregar', { tarea: 'Con proveedor', responsables: ['Yordy Ortega'], fecha: '2026-11-01' });
  post('guardarAjustes', { correos: { Mateo: 'm@x.com', Ana: 'ana@x.com' }, semanal: false });
  post('enviarResumenSemanal', {});
  const para = (c) => correos.find((m) => m.to === c).htmlBody;
  assert.match(para('m@x.com'), /Con proveedor/);
  assert.match(para('ana@x.com'), /Con proveedor/);
  assert.match(para('m@x.com'), /Pagar luz/);
  assert.doesNotMatch(para('ana@x.com'), /Pagar luz/); // es de Mateo
});

test('los avisos se guardan como minutos, sin repetir y de mayor a menor', () => {
  const { post, hojas } = cargar();
  const r = post('agregar', { tarea: 'Con aviso', responsables: ['Mateo', 'Yordy'], fecha: '2026-12-05', avisos: [30, 1440, 30, 0, 99999] });
  assert.deepEqual(r.pendiente.avisos, [1440, 30]);
  assert.deepEqual(r.pendiente.responsables, ['Mateo', 'Yordy']);
  assert.equal(hojas.PENDIENTES.datos.at(-1)[COLUMNAS.indexOf('avisos')], '1440,30');
  const a = post('actualizar', { original: 'Con aviso', cambios: { avisos: [5, 2880] } });
  assert.deepEqual(a.pendiente.avisos, [2880, 5]);
  assert.deepEqual(post('actualizar', { original: 'Con aviso', cambios: { avisos: [] } }).pendiente.avisos, []);
});

test('pasa a la versión 3: agrega el encabezado "avisos" sin tocar los pendientes', () => {
  const { post, hojas, props } = cargar({
    props: { panel_esquema: '2' },
    hojas: {
      PENDIENTES: [COLUMNAS.slice(0, -1), fila({ id: 'p1', tarea: 'Vieja', estado: 'En curso', responsables: 'Mateo' }).slice(0, -1)],
      COMENTARIOS: [['id', 'tareaId', 'autor', 'fecha', 'texto']],
      HISTORIAL: [['tareaId', 'usuario', 'fecha', 'texto']],
    },
  });
  const { tareas } = post('leer', {});
  assert.deepEqual(hojas.PENDIENTES.datos[0], COLUMNAS);
  assert.equal(tareas[0].tarea, 'Vieja');
  assert.deepEqual(tareas[0].avisos, []);
  assert.equal(props.panel_esquema, '3');
});
