// Pruebas de code.gs sin Google: se carga el script con una hoja de cálculo simulada en memoria.
//   node --test app-script/api.test.mjs
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';

const codigo = readFileSync(new URL('./code.gs', import.meta.url), 'utf8');
const ENCABEZADO = ['Tarea', 'Estado', 'Responsables', 'Dias restantes', 'Prioridad', 'Local', 'Fecha de entrega', 'Notas'];

const mostrar = (v) => (v instanceof Date ? `${v.getDate()}/${v.getMonth() + 1}/${v.getFullYear()}` : String(v ?? ''));

/** Lista desplegable simulada. Con rechazar = true, la hoja no acepta valores fuera de la lista (como Sheets). */
function regla(lista, rechazar = true) {
  return {
    lista,
    rechazar,
    getCriteriaType: () => 'VALUE_IN_LIST',
    getCriteriaValues: () => [lista, true],
    copy() {
      let nueva = lista;
      return {
        requireValueInList(l) { nueva = l; return this; },
        build: () => regla(nueva, rechazar),
      };
    },
  };
}

/** Hoja simulada: una matriz de celdas. Cuenta las llamadas para ver cuánto trabaja cada acción. */
function crearHoja(nombre, filas, llamadas) {
  const datos = filas.map((f) => [...f]);
  const validaciones = {};
  const hoja = {
    datos,
    validaciones,
    getName: () => nombre,
    getLastRow: () => {
      for (let i = datos.length - 1; i >= 0; i--) if (datos[i].some((c) => c !== '' && c != null)) return i + 1;
      return 0;
    },
    getLastColumn: () => Math.max(0, ...datos.map((f) => f.length)),
    getMaxRows: () => Math.max(datos.length, 50),
    getMaxColumns: () => 8,
    insertRowAfter: () => {},
    deleteRow: (r) => datos.splice(r - 1, 1),
    insertColumnsAfter: () => {},
    getRange(r, c, nr = 1, nc = 1) {
      llamadas.n++;
      const celda = (i, j) => {
        while (datos.length < r + i) datos.push([]);
        return datos[r - 1 + i][c - 1 + j];
      };
      const poner = (i, j, v) => {
        const vr = validaciones[c + j];
        if (vr && vr.rechazar && v !== '' && v != null && !vr.lista.includes(v)) {
          throw new Error(`Los datos que ingresaste en la celda ${nombre}!R${r + i}C${c + j} infringen las reglas de validación.`);
        }
        while (datos.length < r + i) datos.push([]);
        datos[r - 1 + i][c - 1 + j] = v;
      };
      const matriz = (fn) => Array.from({ length: nr }, (_, i) => Array.from({ length: nc }, (_, j) => fn(i, j)));
      const rango = {
        getValues: () => matriz((i, j) => celda(i, j) ?? ''),
        getDisplayValues: () => matriz((i, j) => mostrar(celda(i, j))),
        getDisplayValue: () => mostrar(celda(0, 0)),
        getValue: () => celda(0, 0) ?? '',
        setValues: (v) => { v.forEach((f, i) => f.forEach((x, j) => poner(i, j, x))); return rango; },
        setValue: (v) => { poner(0, 0, typeof v === 'string' && v.startsWith("'") ? v.slice(1) : v); return rango; },
        clearContent: () => { matriz((i, j) => poner(i, j, '')); return rango; },
        getFormula: () => (c === 4 ? '=X' : ''),
        getFormulas: () => matriz(() => '=X'),
        copyTo: () => {},
        getNumberFormat: () => 'd/M/yyyy',
        getDataValidation: () => validaciones[c] ?? null,
        setDataValidation: (v) => { validaciones[c] = v; return rango; },
        setNumberFormat: () => rango,
        setFontWeight: () => rango,
        getA1Notation: () => `R${r}C${c}`,
        getSheet: () => hoja,
      };
      return rango;
    },
  };
  return hoja;
}

function cargar() {
  const llamadas = { n: 0 };
  const props = { panel_api_token_v1: 'tok' };
  const hojas = {
    'EQUIPO DINAMITA': crearHoja('EQUIPO DINAMITA', [ENCABEZADO], llamadas),
    MATEO: crearHoja('MATEO', [ENCABEZADO, ['Pagar luz', 'En curso', 'Mateo', '=X', 'Medio', 'IDV', new Date(2026, 11, 2), 'Nota vieja']], llamadas),
    JOSS: crearHoja('JOSS', [ENCABEZADO], llamadas),
  };
  const libro = {
    getSheets: () => Object.values(hojas),
    getSheetByName: (n) => hojas[n] ?? null,
    insertSheet: (n) => (hojas[n] = crearHoja(n, [], llamadas)),
    getSpreadsheetTimeZone: () => 'America/Guayaquil',
  };
  const g = {
    SpreadsheetApp: {
      getActiveSpreadsheet: () => libro,
      flush: () => {},
      DataValidationCriteria: { VALUE_IN_LIST: 'VALUE_IN_LIST' },
    },
    PropertiesService: { getScriptProperties: () => ({ getProperty: (k) => props[k] ?? null, setProperty: (k, v) => { props[k] = v; } }) },
    LockService: { getDocumentLock: () => ({ tryLock: () => true, releaseLock: () => {} }) },
    Utilities: {
      parseDate: (s) => { const [a, m, d] = s.split('-').map(Number); return new Date(a, m - 1, d); },
      formatDate: () => '2026-11-30T10:00',
    },
    Session: { getScriptTimeZone: () => 'America/Guayaquil' },
    ScriptApp: { WeekDay: {}, getProjectTriggers: () => [] },
    MailApp: { sendEmail: () => {} },
    ContentService: { createTextOutput: (t) => ({ setMimeType: () => JSON.parse(t) }), MimeType: { JSON: 'json' } },
  };
  const api = new Function(...Object.keys(g), `${codigo}\nreturn { doPost };`)(...Object.values(g));
  const post = (accion, datos) => {
    const r = api.doPost({ postData: { contents: JSON.stringify({ token: 'tok', accion, datos }) } });
    if (!r.ok) throw new Error(r.error);
    return r.resultado;
  };
  return { post, hojas, llamadas };
}

test('agregar devuelve el pendiente creado, igual que lo mandaría "leer"', () => {
  const { post } = cargar();
  const r = post('agregar', {
    tarea: 'Comprar luces', responsables: ['Mateo'], estado: 'No iniciada', prioridad: 'Alta', locales: ['IDV', 'AQUA'],
    fecha: '2026-12-05', hora: '09:30', notas: 'Dos cajas', checklist: [{ t: 'Cotizar', ok: false }], etiquetas: ['compras'], actor: 'Mateo',
  });
  assert.equal(r.pendiente.tarea, 'Comprar luces');
  assert.equal(r.pendiente.fecha, '2026-12-05');
  assert.equal(r.pendiente.hora, '09:30');
  assert.equal(r.pendiente.local, 'IDV, AQUA');
  assert.deepEqual(r.pendiente.checklist, [{ t: 'Cotizar', ok: false }]);
  assert.deepEqual(r.pendiente.etiquetas, ['compras']);
  const leido = post('leer', {}).tareas.find((t) => t.tarea === 'Comprar luces');
  assert.deepEqual(r.pendiente, leido);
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
  assert.equal(r.pendiente.hora, '08:00');
  assert.equal(r.pendiente.ultimoCambio, '2026-11-30');
  const leido = post('leer', {}).tareas;
  assert.equal(leido.length, 1);
  assert.deepEqual(r.pendiente, leido[0]);
});

test('actualizar solo el nombre conserva checklist y etiquetas', () => {
  const { post } = cargar();
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { checklist: [{ t: 'Factura', ok: true }], etiquetas: ['casa'] } });
  const r = post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { tarea: 'Luz de diciembre' } });
  assert.deepEqual(r.pendiente.checklist, [{ t: 'Factura', ok: true }]);
  assert.deepEqual(r.pendiente.etiquetas, ['casa']);
  assert.deepEqual(post('leer', {}).tareas[0].checklist, [{ t: 'Factura', ok: true }]);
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
  assert.equal(r.resultados[0].pendiente.prioridad, 'Alta');
  assert.match(r.resultados[1].error, /No encontré/);
});

test('una edición simple hace pocas llamadas a la hoja', () => {
  const { post, llamadas } = cargar();
  llamadas.n = 0;
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { prioridad: 'Alta' } });
  assert.ok(llamadas.n <= 12, `hizo ${llamadas.n} llamadas`);
});

test('las listas empiezan con las de la hoja y se editan completas', () => {
  const { post } = cargar();
  const leido = post('leer', {});
  assert.deepEqual(leido.listas.prioridades, ['Alta', 'Medio', 'Bajo', 'Próximo año']);
  assert.deepEqual(leido.protegidas, ['No iniciada', 'Bloqueada', 'Completada']);
  const r = post('guardarListas', {
    estados: ['No iniciada', 'En revisión', 'Bloqueada', 'Completada'],
    prioridades: ['Urgente', 'Alta', 'Baja'],
    locales: ['IDV', 'LDU'],
  });
  assert.deepEqual(r.listas.prioridades, ['Urgente', 'Alta', 'Baja']);
  // Todas las pestañas usan las mismas listas, en el orden elegido.
  assert.deepEqual(r.config.MATEO.estados, ['No iniciada', 'En revisión', 'Bloqueada', 'Completada']);
  assert.deepEqual(post('leer', {}).config.JOSS.locales, ['IDV', 'LDU']);
});

test('renombrar una opción la cambia también en los pendientes', () => {
  const { post, hojas } = cargar();
  hojas.MATEO.datos[1][5] = 'IDV, AQUA';
  const r = post('guardarListas', {
    estados: ['No iniciada', 'Trabajando', 'Bloqueada', 'Completada'],
    prioridades: ['Alta', 'Media', 'Bajo'],
    locales: ['Ilustre', 'AQUA'],
    renombrar: [
      { tipo: 'estados', de: 'En curso', a: 'Trabajando' },
      { tipo: 'prioridades', de: 'Medio', a: 'Media' },
      { tipo: 'locales', de: 'IDV', a: 'Ilustre' },
    ],
  });
  assert.equal(r.pendientesCambiados, 1);
  const t = post('leer', {}).tareas[0];
  assert.equal(t.estado, 'Trabajando');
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

test('la app anterior (guardarOpciones con solo las agregadas) no borra las de la hoja', () => {
  const { post } = cargar();
  post('guardarOpciones', { estados: ['En revisión'], prioridades: [], locales: ['EVE6'] });
  let l = post('leer', {}).listas;
  assert.ok(l.estados.includes('En curso') && l.estados.includes('En revisión'));
  assert.ok(l.locales.includes('IDV') && l.locales.includes('EVE6'));
  assert.deepEqual(post('leer', {}).opcionesExtra.locales, ['EVE6']);
  post('guardarOpciones', { estados: [], prioridades: [], locales: ['EVE6'] });
  l = post('leer', {}).listas;
  assert.ok(!l.estados.includes('En revisión') && l.estados.includes('En curso'));
});

test('renombrar solo en mayúsculas/minúsculas (AGENDADO → Agendado) aunque la hoja rechace valores fuera de su lista', () => {
  const { post, hojas } = cargar();
  hojas.MATEO.datos[1][1] = 'AGENDADO';
  hojas.MATEO.validaciones[2] = regla(['No iniciada', 'En curso', 'Bloqueada', 'Completada', 'AGENDADO']);
  hojas.MATEO.validaciones[5] = regla(['Alta', 'Medio', 'Bajo']);
  const estados = post('leer', {}).listas.estados.map((e) => (e === 'AGENDADO' ? 'Agendado' : e));
  const r = post('guardarListas', {
    estados,
    prioridades: ['Alta', 'Medio', 'Bajo', 'Urgente'],
    locales: ['IDV'],
    renombrar: [{ tipo: 'estados', de: 'AGENDADO', a: 'Agendado' }],
  });
  assert.equal(r.pendientesCambiados, 1);
  assert.deepEqual(r.avisos, []);
  assert.equal(post('leer', {}).tareas[0].estado, 'Agendado');
  assert.ok(post('leer', {}).listas.estados.includes('Agendado'));
  assert.ok(!post('leer', {}).listas.estados.includes('AGENDADO'));
  // Las listas desplegables de la hoja quedan como las de la app (y se puede elegir lo nuevo).
  assert.deepEqual(hojas.MATEO.validaciones[2].lista, estados);
  assert.deepEqual(hojas.MATEO.validaciones[5].lista, ['Alta', 'Medio', 'Bajo', 'Urgente']);
  post('actualizar', { original: 'Pagar luz', actor: 'Mateo', cambios: { prioridad: 'Urgente' } });
  assert.equal(post('leer', {}).tareas[0].prioridad, 'Urgente');
});
