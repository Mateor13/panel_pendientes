/**
 * Panel de Pendientes — versión en vivo, sin Claude.
 * Se pega en el Apps Script de la propia hoja "Pendientes"
 * (Extensiones > Apps Script). Lee y escribe las pestañas directamente.
 */

// Opciones de cada pestaña (las mismas listas desplegables que tiene la hoja).
// Si agregas una opción nueva en la hoja, agrégala aquí también.
var LOCALES_BASE = ['GENERAL', 'LDU', 'IDV', 'AQUA', 'ISLA KONG', 'EVE1 (SIERRA)', 'EVE2 (SIERRA)', 'EVE3 (COSTA)', 'EVE4 (COSTA)', 'EVE5 (COSTA)'];
var LOCALES_JOSS = LOCALES_BASE.concat(['TROPI BURGER', 'KFC']);

var PESTANAS_BASE = {
  'MATEO': {
    estados: ['No iniciada', 'En curso', 'Bloqueada', 'Completada'],
    prioridades: ['Alta', 'Medio', 'Bajo'],
    locales: LOCALES_BASE
  },
  'JOSS': {
    estados: ['No iniciada', 'En curso', 'Bloqueada', 'Completada', 'AGENDADO'],
    prioridades: ['Alta', 'Medio', 'Bajo', 'Próximo año'],
    locales: LOCALES_JOSS
  },
  'EQUIPO DINAMITA': {
    estados: ['No iniciada', 'En curso', 'Bloqueada', 'Completada', 'AGENDADO'],
    prioridades: ['Alta', 'Medio', 'Bajo', 'Próximo año'],
    locales: LOCALES_JOSS
  }
};

// ---------- Personal (lista editable) ----------
// Mateo y Joss son fijos. Cada persona agregada tiene su propia pestaña (su nombre en mayúsculas).
var CLAVE_PERSONAL = 'panel_personal_v1';
var BASE_PERSONAL = ['Mateo', 'Joss'];
var HOJA_EQUIPO = 'EQUIPO DINAMITA';

function normNombre_(s) {
  var t = String(s == null ? '' : s);
  try { t = t.normalize('NFD').replace(/[\u0300-\u036f]/g, ''); } catch (e) { /* sin normalize */ }
  return t.toLowerCase().replace(/\s+/g, ' ').trim();
}

function personasExtra_() {
  try {
    var a = JSON.parse(PropertiesService.getScriptProperties().getProperty(CLAVE_PERSONAL) || '[]');
    return Array.isArray(a) ? a.filter(function (n) { return typeof n === 'string' && n; }) : [];
  } catch (e) { return []; }
}

function personal_() { return BASE_PERSONAL.concat(personasExtra_()); }

function tabDe_(nombre) { return nombre === 'Mateo' ? 'MATEO' : (nombre === 'Joss' ? 'JOSS' : String(nombre).toUpperCase()); }

// ---------- Opciones agregadas desde la app (estados, prioridades y locales nuevos) ----------
// Se suman a las de todas las pestañas. Las de PESTANAS_BASE son fijas (las usa la hoja).
var CLAVE_OPCIONES = 'panel_opciones_v1';
var TIPOS_OPCION = ['estados', 'prioridades', 'locales'];
var MAX_OPCIONES = 40;

function opcionesExtra_() {
  var o = {};
  try { o = JSON.parse(PropertiesService.getScriptProperties().getProperty(CLAVE_OPCIONES) || '{}') || {}; } catch (e) { o = {}; }
  var r = {};
  TIPOS_OPCION.forEach(function (t) {
    r[t] = Array.isArray(o[t]) ? o[t].filter(function (x) { return typeof x === 'string' && x; }) : [];
  });
  return r;
}

function unirSinRepetir_(base, extra) {
  var vistos = {}, out = [];
  base.concat(extra).forEach(function (x) {
    var k = clave_(x);
    if (!vistos[k]) { vistos[k] = 1; out.push(x); }
  });
  return out;
}

function construirPestanas_() {
  var o = {}, extra = opcionesExtra_();
  var con = function (cfg) {
    return {
      estados: unirSinRepetir_(cfg.estados, extra.estados),
      prioridades: unirSinRepetir_(cfg.prioridades, extra.prioridades),
      locales: unirSinRepetir_(cfg.locales, extra.locales)
    };
  };
  Object.keys(PESTANAS_BASE).forEach(function (k) { o[k] = con(PESTANAS_BASE[k]); });
  personasExtra_().forEach(function (n) { o[tabDe_(n)] = con(PESTANAS_BASE[HOJA_EQUIPO]); });
  return o;
}

/**
 * Reemplaza las opciones agregadas. o = {estados: [..], prioridades: [..], locales: [..]}.
 * Quitar una opción no cambia los pendientes que ya la usan.
 */
function guardarOpciones(o) {
  o = o || {};
  var base = {};
  TIPOS_OPCION.forEach(function (t) {
    base[t] = {};
    Object.keys(PESTANAS_BASE).forEach(function (k) { PESTANAS_BASE[k][t].forEach(function (x) { base[t][clave_(x)] = 1; }); });
  });
  var r = {};
  TIPOS_OPCION.forEach(function (t) {
    var vistos = {};
    r[t] = (Array.isArray(o[t]) ? o[t] : []).map(function (x) { return limpiar_(x, 30); }).filter(function (x) {
      var k = clave_(x);
      if (!x || base[t][k] || vistos[k]) return false;
      vistos[k] = 1;
      return true;
    });
    if (r[t].length > MAX_OPCIONES) throw new Error('Máximo ' + MAX_OPCIONES + ' ' + t + ' agregados.');
    r[t].forEach(function (x) {
      if (/^[=+\-@]/.test(x) || /,/.test(x)) throw new Error('«' + x + '» no puede empezar con = + - @ ni llevar comas.');
    });
  });
  PropertiesService.getScriptProperties().setProperty(CLAVE_OPCIONES, JSON.stringify(r));
  PESTANAS = construirPestanas_();
  return {config: PESTANAS, opcionesExtra: r};
}
var PESTANAS = construirPestanas_();

// Orden de lectura: equipo, Mateo, Joss y luego el resto.
function ordenPestanas_() {
  return [HOJA_EQUIPO].concat(Object.keys(PESTANAS).filter(function (k) { return k !== HOJA_EQUIPO; }));
}

// "Mateo Torres" y "Mateo" cuentan como Mateo; "Anais" no cuenta como "Ana".
function coincideNombre_(responsable, persona) {
  var r = normNombre_(responsable), q = normNombre_(persona);
  return r === q || r.indexOf(q + ' ') === 0;
}

function personasDe_(responsables) {
  return personal_().filter(function (p) { return (responsables || []).some(function (r) { return coincideNombre_(r, p); }); });
}

// Una sola persona del personal -> su pestaña; dos o más -> equipo; ninguna -> MATEO.
function hojaPara_(responsables) {
  var ps = personasDe_(responsables);
  if (ps.length >= 2) return HOJA_EQUIPO;
  return ps.length === 1 ? tabDe_(ps[0]) : 'MATEO';
}

function crearHojaPersona_(nombre) {
  var ss = SpreadsheetApp.getActiveSpreadsheet(), tab = tabDe_(nombre), byName = hojasPorNombre_();
  if (byName[tab]) return byName[tab];
  var src = byName[HOJA_EQUIPO] || byName['MATEO'], sh;
  if (src) {
    sh = src.copyTo(ss);
    sh.setName(tab);
    var last = sh.getLastRow();
    if (last > 2) sh.deleteRows(3, last - 2);
    if (last >= 2) { sh.getRange(2, 1, 1, 3).clearContent(); sh.getRange(2, 5, 1, 4).clearContent(); }
  } else {
    sh = ss.insertSheet(tab);
    sh.getRange(1, 1, 1, 8).setValues([['Tarea', 'Estado', 'Responsables', 'Dias restantes', 'Prioridad', 'Local', 'Fecha de entrega', 'Notas']]);
  }
  return sh;
}

/** Agrega una persona: crea su pestaña y guarda su correo (opcional). p = {nombre, correo?} */
function agregarPersona(p) {
  p = p || {};
  var nombre = String(p.nombre || '').replace(/\s+/g, ' ').trim();
  if (!/^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ][A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]{1,19}$/.test(nombre)) throw new Error('El nombre debe tener entre 2 y 20 letras.');
  nombre = nombre.charAt(0).toUpperCase() + nombre.slice(1);
  var nuevo = normNombre_(nombre);
  if (nuevo === normNombre_('Equipo') || nuevo === 'equipo dinamita') throw new Error('Ese nombre está reservado.');
  personal_().forEach(function (e) {
    var q = normNombre_(e);
    if (q === nuevo || q.indexOf(nuevo + ' ') === 0 || nuevo.indexOf(q + ' ') === 0) throw new Error('Ya hay alguien con un nombre parecido: ' + e + '.');
  });
  var correo = String(p.correo || '').trim();
  if (correo && !/^[^\s@,;]+@[^\s@,;]+\.[^\s@,;]+$/.test(correo)) throw new Error('El correo no es válido.');
  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(20000)) throw new Error('La hoja está ocupada, intenta de nuevo en un momento.');
  try {
    crearHojaPersona_(nombre);
    var extra = personasExtra_();
    extra.push(nombre);
    PropertiesService.getScriptProperties().setProperty(CLAVE_PERSONAL, JSON.stringify(extra));
    PESTANAS = construirPestanas_();
    if (correo) {
      var a = leerAjustes_();
      a.correos[nombre] = correo;
      PropertiesService.getScriptProperties().setProperty(CLAVE_AJUSTES, JSON.stringify(a));
    }
    SpreadsheetApp.flush();
    return {personal: personal_(), hoja: tabDe_(nombre)};
  } finally {
    lock.releaseLock();
  }
}

/** Quita a una persona agregada (Mateo y Joss no se pueden quitar). Su pestaña queda en la hoja, sin borrarse. */
function quitarPersona(nombre) {
  nombre = String(nombre || '');
  var extra = personasExtra_();
  if (extra.indexOf(nombre) < 0) throw new Error('Esa persona no se puede quitar.');
  PropertiesService.getScriptProperties().setProperty(CLAVE_PERSONAL, JSON.stringify(extra.filter(function (n) { return n !== nombre; })));
  PESTANAS = construirPestanas_();
  return {personal: personal_(), hoja: tabDe_(nombre)};
}

function doGet() {
  return HtmlService.createHtmlOutputFromFile('Index')
    .setTitle('Panel de Pendientes')
    .addMetaTag('viewport', 'width=device-width, initial-scale=1')
    .addMetaTag('apple-mobile-web-app-capable', 'yes')
    .addMetaTag('mobile-web-app-capable', 'yes');
}

function hojasPorNombre_() {
  var byName = {};
  SpreadsheetApp.getActiveSpreadsheet().getSheets().forEach(function (sh) {
    byName[sh.getName().trim().toUpperCase()] = sh;
  });
  return byName;
}

// Devuelve los valores tal como se ven en la hoja (fechas y "Dias restantes" incluidos).
function getData() {
  var byName = hojasPorNombre_();

  function read(name, maxRows) {
    var sh = byName[name];
    if (!sh) return [];
    var rows = Math.min(sh.getLastRow(), maxRows || sh.getLastRow());
    if (rows < 1) return [];
    return sh.getRange(1, 1, rows, 8).getDisplayValues();
  }

  var otras = {};
  personasExtra_().forEach(function (n) { otras[tabDe_(n)] = read(tabDe_(n)); });
  return {
    equipo: read('EQUIPO DINAMITA'),
    mateo: read('MATEO'),
    joss: read('JOSS'),
    otras: otras,
    personal: personal_(),
    config: PESTANAS,
    extras: leerExtras_(),
    estado: leerEstado_(),
    leido: Utilities.formatDate(new Date(), Session.getScriptTimeZone(), 'HH:mm')
  };
}

function limpiar_(s, max) {
  return String(s == null ? '' : s).replace(/\s+/g, ' ').trim().slice(0, max);
}

// Notas: se conservan los saltos de línea (sin líneas vacías de más).
function limpiarNotas_(s) {
  return String(s == null ? '' : s).replace(/\r/g, '').split('\n')
    .map(function (l) { return l.replace(/[ \t]+/g, ' ').trim(); }).join('\n')
    .replace(/\n{3,}/g, '\n\n').trim().slice(0, 2000);
}

// Un texto que empieza con = + - @ se guardaría como fórmula: se fuerza a texto.
function seguro_(s) {
  return /^[=+\-@]/.test(s) ? "'" + s : s;
}

function clave_(s) {
  return String(s).toLowerCase().replace(/\s+/g, ' ').trim();
}

// Escribe la fecha de entrega y comprueba que la celda la muestre (d/M/yyyy).
// - Si la columna es de tipo texto ("@"), se escribe el texto d/M/yyyy.
// - Si es de fecha, se escribe una fecha real; si Google no la acepta o la celda queda vacía
//   o con un número raro, se prueba con texto d/M/yyyy y por último con el número de serie.
function escribirFecha_(celda, fecha) {
  var texto = fecha.getDate() + '/' + (fecha.getMonth() + 1) + '/' + fecha.getFullYear();
  var serie = Math.round((Date.UTC(fecha.getFullYear(), fecha.getMonth(), fecha.getDate()) - Date.UTC(1899, 11, 30)) / 86400000);
  var esTexto = false;
  try { esTexto = celda.getNumberFormat() === '@'; } catch (e0) { /* sin dato: se prueba de las dos formas */ }
  if (!esTexto) {
    try { celda.setNumberFormat('d/M/yyyy'); } catch (e) { /* formato propio de la columna de la tabla: se respeta */ }
  }
  var intentos = esTexto
    ? [function () { celda.setValue(texto); }]
    : [function () { celda.setValue(fecha); }, function () { celda.setValue(texto); }, function () { celda.setValue(serie); }];
  var ultimoError = null;
  for (var i = 0; i < intentos.length; i++) {
    try {
      intentos[i]();
      SpreadsheetApp.flush();
      if (/^\d{1,2}\/\d{1,2}\/\d{4}$/.test(String(celda.getDisplayValue()).trim())) return;
    } catch (err) {
      ultimoError = err;
    }
  }
  // Ningún intento dejó la fecha visible: se deja como texto, que al menos se ve.
  try {
    celda.setValue(texto);
  } catch (e3) {
    throw new Error('No pude escribir la fecha en ' + celda.getSheet().getName() + '!' + celda.getA1Notation() + ': ' + (ultimoError || e3).message);
  }
}

// Lo que el usuario dejó a medias en el panel (borrador del formulario y preferencias de vista),
// para que no se pierda al recargar. Se guarda por usuario.
var CLAVE_ESTADO = 'panel_estado_v1';

function guardarEstado(texto) {
  texto = String(texto == null ? '' : texto);
  if (texto.length > 8500) return false;
  try { JSON.parse(texto); } catch (e) { return false; }
  try {
    PropertiesService.getUserProperties().setProperty(CLAVE_ESTADO, texto);
    return true;
  } catch (e2) {
    return false;
  }
}

function leerEstado_() {
  try { return PropertiesService.getUserProperties().getProperty(CLAVE_ESTADO) || ''; } catch (e) { return ''; }
}

// ---------- Hora y checklist ----------
// ---------- Datos extra por tarea ----------
// Se guardan en una pestaña aparte (PANEL_EXTRA), una fila por tarea, para no tocar las columnas
// de las tablas MATEO / JOSS / EQUIPO DINAMITA. La tarea se identifica por su nombre.
// Columnas: Clave | Tarea | Hora | Checklist (JSON) | Datos (JSON: hora fin, inicio, repetición,
// etiquetas, bloqueo, comentarios, historial).
var HOJA_EXTRA = 'PANEL_EXTRA';
var MAX_CHECK = 30;
var MAX_COM = 60;
var MAX_HIS = 40;
var MAX_TAGS = 8;
var RECS = ['diaria', 'laborables', 'semanal', 'quincenal', 'mensual'];
var COLS_EXTRA = 5;

function horaNorm_(s) {
  var m = /^(\d{1,2}):(\d{2})(?::\d{2})?\s*([AaPp]\.?[Mm]\.?)?$/.exec(String(s == null ? '' : s).trim());
  if (!m) return '';
  var hh = +m[1], mm = +m[2];
  if (m[3]) {
    var pm = /^[Pp]/.test(m[3]);
    if (pm && hh < 12) hh += 12;
    if (!pm && hh === 12) hh = 0;
  }
  if (hh > 23 || mm > 59) return '';
  return ('0' + hh).slice(-2) + ':' + ('0' + mm).slice(-2);
}

function horaValida_(h) {
  h = String(h == null ? '' : h).trim();
  if (!h) return '';
  if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(h)) throw new Error('Hora no válida.');
  return h;
}

function isoValido_(s) {
  s = String(s == null ? '' : s).trim();
  if (!s) return '';
  if (!/^\d{4}-\d{2}-\d{2}$/.test(s)) throw new Error('Fecha no válida.');
  return s;
}

// Acepta el formato actual {t, ok, f?} y también formatos anteriores, para no perder pasos ya guardados:
// textos sueltos ("[x] Comprar", "✓ Comprar", "Comprar") y objetos {texto|text|nombre|titulo, hecho|done|checked|listo}.
function pasoDe_(x) {
  if (x == null) return null;
  if (typeof x === 'string' || typeof x === 'number') {
    var s = String(x).trim();
    var hecho = /^(\[[xX✓✔]\]|[✓✔☑✅])\s*/.test(s);
    s = s.replace(/^(\[[ xX✓✔]?\]|[☐✓✔☑✅]|[-•*])\s*/, '');
    return {t: limpiar_(s, 120), ok: hecho};
  }
  if (typeof x !== 'object') return null;
  var t = x.t != null ? x.t : (x.texto != null ? x.texto : (x.text != null ? x.text :
      (x.nombre != null ? x.nombre : (x.titulo != null ? x.titulo : (x.title != null ? x.title : x.item)))));
  var ok = 'ok' in x ? x.ok : ('hecho' in x ? x.hecho : ('done' in x ? x.done :
      ('checked' in x ? x.checked : ('listo' in x ? x.listo : x.completado))));
  var o = {t: limpiar_(t, 120), ok: ok === true || ok === 'true' || ok === 1 || ok === 'TRUE'};
  if (/^\d{4}-\d{2}-\d{2}$/.test(String(x.f || ''))) o.f = String(x.f);
  return o;
}

function limpiarLista_(arr) {
  if (!Array.isArray(arr)) return [];
  return arr.slice(0, MAX_CHECK).map(pasoDe_).filter(function (x) { return x && x.t; });
}

// La celda de la checklist: JSON; si no lo es (texto escrito a mano), una línea o un ";" por paso.
function listaDeCelda_(texto) {
  texto = String(texto || '').trim();
  if (!texto) return [];
  try {
    var v = JSON.parse(texto);
    if (Array.isArray(v)) return v;
    if (v && Array.isArray(v.c)) return v.c;
    if (v && Array.isArray(v.items)) return v.items;
  } catch (e) { /* no es JSON */ }
  return texto.split(/\r?\n|;/).map(function (l) { return l.trim(); }).filter(Boolean);
}

function limpiarTags_(arr) {
  if (!Array.isArray(arr)) return [];
  var vistos = {}, out = [];
  arr.forEach(function (t) {
    t = limpiar_(String(t == null ? '' : t).replace(/^#/, ''), 24);
    var k = t.toLowerCase();
    if (t && !vistos[k] && out.length < MAX_TAGS) { vistos[k] = 1; out.push(t); }
  });
  return out;
}

function limpiarBloqueo_(b) {
  if (!b || typeof b !== 'object') return null;
  var m = limpiar_(b.m, 200), q = limpiar_(b.q, 40), d = limpiar_(b.d, 200);   // d: tarea de la que depende
  if (!(m || q || d)) return null;
  var o = {m: m, q: q};
  if (d) o.d = d;
  return o;
}

function limpiarCom_(arr) {
  if (!Array.isArray(arr)) return [];
  return arr.slice(-MAX_COM).map(function (x) {
    return {u: limpiar_(x && x.u, 20), t: String((x && x.t) || '').replace(/\s+/g, ' ').trim().slice(0, 500), f: limpiar_(x && x.f, 16)};
  }).filter(function (x) { return x.t; });
}

function limpiarHis_(arr) {
  if (!Array.isArray(arr)) return [];
  return arr.slice(-MAX_HIS).map(function (x) {
    return {u: limpiar_(x && x.u, 20), x: limpiar_(x && x.x, 200), f: limpiar_(x && x.f, 16)};
  }).filter(function (x) { return x.x; });
}

function limpiarDatos_(d) {
  d = d || {};
  var o = {};
  var hf = horaNorm_(d.hf); if (hf) o.hf = hf;
  if (/^\d{4}-\d{2}-\d{2}$/.test(String(d.ini || ''))) o.ini = String(d.ini);
  if (RECS.indexOf(d.rec) >= 0) o.rec = d.rec;
  var tg = limpiarTags_(d.tags); if (tg.length) o.tags = tg;
  var b = limpiarBloqueo_(d.blq); if (b) o.blq = b;
  var cm = limpiarCom_(d.com); if (cm.length) o.com = cm;
  var hs = limpiarHis_(d.his); if (hs.length) o.his = hs;
  return o;
}

function hojaExtra_(crear) {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var sh = ss.getSheetByName(HOJA_EXTRA);
  if (!sh && crear) {
    sh = ss.insertSheet(HOJA_EXTRA);
    sh.getRange(1, 1, 1, COLS_EXTRA).setValues([['Clave', 'Tarea', 'Hora', 'Checklist', 'Datos']]);
    try { sh.getRange(1, 1, sh.getMaxRows(), COLS_EXTRA).setNumberFormat('@'); } catch (e) { /* texto plano: cosmético */ }
    try { sh.getRange(1, 1, 1, COLS_EXTRA).setFontWeight('bold'); } catch (e2) { /* cosmético */ }
  } else if (sh && crear && sh.getMaxColumns() < COLS_EXTRA) {
    sh.insertColumnsAfter(sh.getMaxColumns(), COLS_EXTRA - sh.getMaxColumns());
  }
  if (sh && crear && !String(sh.getRange(1, 5).getValue())) {
    try { sh.getRange(1, 5).setNumberFormat('@').setValue('Datos').setFontWeight('bold'); } catch (e3) { /* cosmético */ }
  }
  return sh;
}

function extraDeFila_(f) {
  var c = [], d = {};
  c = listaDeCelda_(f[3]);
  try { d = JSON.parse(f[4] || '{}'); } catch (e2) { d = {}; }
  return {h: horaNorm_(f[2]), c: limpiarLista_(c), d: limpiarDatos_(d)};
}

// {clave: {h, c:[{t, ok, f?}], hf?, ini?, rec?, tags?, blq?, com?, his?}}
function leerExtras_() {
  var out = {};
  try {
    var sh = hojaExtra_(false);
    if (!sh || sh.getLastRow() < 2) return out;
    var cols = Math.min(COLS_EXTRA, sh.getLastColumn());
    sh.getRange(2, 1, sh.getLastRow() - 1, COLS_EXTRA).getDisplayValues().forEach(function (f) {
      var k = clave_(f[0]);
      if (!k) return;
      var e = extraDeFila_(f);
      var o = {h: e.h, c: e.c};
      Object.keys(e.d).forEach(function (n) { o[n] = e.d[n]; });
      out[k] = o;
    });
  } catch (err) {
    return {};
  }
  return out;
}

// Diagnóstico: ejecútalo desde el editor y mira el registro. Dice cuántas filas de PANEL_EXTRA
// tienen checklist y cuántos pasos se leen de ellas (sin mostrar su contenido).
function diagnosticarChecklist() {
  var sh = hojaExtra_(false);
  if (!sh || sh.getLastRow() < 2) { Logger.log('No existe la pestaña ' + HOJA_EXTRA + ' o está vacía.'); return; }
  var filas = sh.getRange(2, 1, sh.getLastRow() - 1, Math.min(COLS_EXTRA, sh.getLastColumn())).getDisplayValues();
  var conTexto = 0, conPasos = 0, pasos = 0, formatos = {};
  filas.forEach(function (f) {
    var celda = String(f[3] || '').trim();
    if (!celda) return;
    conTexto++;
    var forma;
    try { var v = JSON.parse(celda); forma = Array.isArray(v) ? 'lista de ' + (v.length ? typeof v[0] + (v[0] && typeof v[0] === 'object' ? ' {' + Object.keys(v[0]).join(',') + '}' : '') : 'nada') : typeof v; }
    catch (e) { forma = 'texto (no JSON)'; }
    formatos[forma] = (formatos[forma] || 0) + 1;
    var n = limpiarLista_(listaDeCelda_(celda)).length;
    if (n) { conPasos++; pasos += n; }
  });
  Logger.log('Filas en ' + HOJA_EXTRA + ': ' + filas.length + ' · columnas: ' + sh.getLastColumn());
  Logger.log('Filas con algo en la columna Checklist: ' + conTexto + ' · formatos: ' + JSON.stringify(formatos));
  Logger.log('Se leen ' + pasos + ' pasos en ' + conPasos + ' tareas.');
}

function filaExtra_(sh, clave) {
  var last = sh.getLastRow();
  var vacio = {fila: 0, h: '', c: [], d: {}};
  if (last < 2) return vacio;
  var datos = sh.getRange(2, 1, last - 1, COLS_EXTRA).getDisplayValues();
  for (var i = 0; i < datos.length; i++) {
    if (clave_(datos[i][0]) === clave) {
      var e = extraDeFila_(datos[i]);
      return {fila: i + 2, h: e.h, c: e.c, d: e.d};
    }
  }
  return vacio;
}

function ahoraTxt_() {
  return Utilities.formatDate(new Date(), SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone(), "yyyy-MM-dd'T'HH:mm");
}

/**
 * Guarda los extras de una tarea. campos: {h, c, hf, ini, rec, tags, blq, com, his, anota: {u, x: [textos]}}
 * Lo que no viene (undefined) no se toca. Si todo queda vacío, se borra la fila.
 */
function guardarExtra_(tarea, campos) {
  var clave = clave_(tarea);
  var sh = hojaExtra_(true);
  var act = filaExtra_(sh, clave);
  var h = 'h' in campos ? campos.h : act.h;
  var c = 'c' in campos ? campos.c : act.c;
  var d = {};
  Object.keys(act.d).forEach(function (k) { d[k] = act.d[k]; });
  ['hf', 'ini', 'rec', 'tags', 'blq', 'com', 'his'].forEach(function (k) { if (k in campos) d[k] = campos[k]; });
  if (campos.anota && campos.anota.x && campos.anota.x.length) {
    var his = (d.his || []).slice();
    var f = ahoraTxt_();
    campos.anota.x.forEach(function (x) { his.push({u: campos.anota.u || '', x: x, f: f}); });
    d.his = his;
  }
  d = limpiarDatos_(d);
  var cJson = c && c.length ? JSON.stringify(c) : '';
  var dJson = Object.keys(d).length ? JSON.stringify(d) : '';
  if (!h && !cJson && !dJson) {
    if (act.fila) sh.deleteRow(act.fila);
    return;
  }
  var fila = act.fila || (sh.getLastRow() + 1);
  if (fila > sh.getMaxRows()) sh.insertRowAfter(sh.getMaxRows());
  var r = sh.getRange(fila, 1, 1, COLS_EXTRA);
  try { r.setNumberFormat('@'); } catch (e) { /* ya es texto */ }
  r.setValues([[clave, limpiar_(tarea, 200), h || '', cJson, dJson]]);
}

function renombrarExtra_(viejo, nuevo) {
  var sh = hojaExtra_(false);
  if (!sh) return;
  var act = filaExtra_(sh, clave_(viejo));
  if (!act.fila) return;
  sh.getRange(act.fila, 1, 1, 2).setValues([[clave_(nuevo), limpiar_(nuevo, 200)]]);
}

// ---------- Fechas y repetición ----------
function parseTexto_(s) {   // 'd/M/yyyy' o 'yyyy-MM-dd' -> Date local, o null
  s = String(s == null ? '' : s).trim();
  var m = /^(\d{1,2})\/(\d{1,2})\/(\d{4})$/.exec(s);
  if (m) return new Date(+m[3], +m[2] - 1, +m[1]);
  m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  return m ? new Date(+m[1], +m[2] - 1, +m[3]) : null;
}

function isoDe_(d) {
  return d.getFullYear() + '-' + ('0' + (d.getMonth() + 1)).slice(-2) + '-' + ('0' + d.getDate()).slice(-2);
}

function sumarDias_(d, n) { return new Date(d.getFullYear(), d.getMonth(), d.getDate() + n); }

function siguiente_(d, rec) {
  if (rec === 'diaria') return sumarDias_(d, 1);
  if (rec === 'semanal') return sumarDias_(d, 7);
  if (rec === 'quincenal') return sumarDias_(d, 14);
  if (rec === 'laborables') {
    var x = sumarDias_(d, 1);
    while (x.getDay() === 0 || x.getDay() === 6) x = sumarDias_(x, 1);
    return x;
  }
  if (rec === 'mensual') {
    var y = d.getFullYear(), m = d.getMonth() + 1, dia = d.getDate();
    var ult = new Date(y, m + 1, 0).getDate();
    return new Date(y, m, Math.min(dia, ult));
  }
  return d;
}

// Próxima fecha de una tarea repetitiva: la primera posterior a la actual que no quede en el pasado.
function proximaFecha_(base, rec, hoy) {
  var d = siguiente_(base, rec), n = 0;
  while (d < hoy && n++ < 500) d = siguiente_(d, rec);
  return d;
}

/**
 * Agrega un pendiente al final de la pestaña elegida.
 * p = {hoja, tarea, estado, prioridad, responsables: [..], locales: [..], fecha: 'yyyy-mm-dd', notas,
 *      hora, horaFin, inicio, repite, etiquetas: [..], bloqueo: {m, q}, checklist, actor}
 * Usa la primera fila vacía de la tabla si la hay; si no, agrega una fila nueva
 * copiando formato, lista desplegable y la fórmula de "Dias restantes" de la fila anterior.
 */
function agregarPendiente(p) {
  p = p || {};
  if (!p.hoja) p.hoja = hojaPara_(p.responsables || []);
  var cfg = PESTANAS[p.hoja];
  if (!cfg) throw new Error('Pestaña no válida.');

  var tarea = limpiar_(p.tarea, 200);
  if (!tarea) throw new Error('Escribe el nombre de la tarea.');

  var estado = p.estado || 'No iniciada';
  if (cfg.estados.indexOf(estado) < 0) throw new Error('Estado no válido para ' + p.hoja + '.');
  var prioridad = p.prioridad || 'Medio';
  if (cfg.prioridades.indexOf(prioridad) < 0) throw new Error('Prioridad no válida para ' + p.hoja + '.');

  var responsables = (p.responsables || []).map(function (r) { return limpiar_(r, 40); })
    .filter(Boolean).slice(0, 6).join(', ');
  if (!responsables) throw new Error('Indica al menos un responsable.');

  var locales = (p.locales || []).filter(function (l) { return cfg.locales.indexOf(l) >= 0; }).join(', ');
  var notas = limpiarNotas_(p.notas);
  var hora = horaValida_(p.hora);
  var horaFin = horaValida_(p.horaFin);
  if (horaFin && !hora) throw new Error('La hora de fin necesita una hora de inicio.');
  if (hora && horaFin && horaFin <= hora) throw new Error('La hora de fin debe ser posterior a la de inicio.');
  var inicio = isoValido_(p.inicio);
  if (p.repite && RECS.indexOf(p.repite) < 0) throw new Error('Repetición no válida.');
  if (p.repite && !p.fecha) throw new Error('Para repetir una tarea necesita fecha de entrega.');
  var lista = limpiarLista_(p.checklist);
  var etiquetas = limpiarTags_(p.etiquetas);
  var bloqueo = estado === 'Bloqueada' ? limpiarBloqueo_(p.bloqueo) : null;
  var actor = limpiar_(p.actor, 20);

  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var fecha = null;
  if (p.fecha) {
    isoValido_(p.fecha);
    fecha = Utilities.parseDate(String(p.fecha), ss.getSpreadsheetTimeZone(), 'yyyy-MM-dd');
  }
  if (inicio && p.fecha && inicio > String(p.fecha)) throw new Error('El inicio no puede ser posterior a la entrega.');

  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(20000)) throw new Error('La hoja está ocupada, intenta de nuevo en un momento.');
  try {
    var byName = hojasPorNombre_();

    // El panel cuenta cada tarea una sola vez por nombre: avisar si ya existe.
    var nueva = clave_(tarea);
    Object.keys(PESTANAS).forEach(function (nombre) {
      var otra = byName[nombre];
      if (!otra || otra.getLastRow() < 2) return;
      otra.getRange(2, 1, otra.getLastRow() - 1, 1).getValues().forEach(function (f) {
        if (clave_(f[0]) === nueva) throw new Error('Ya existe una tarea con ese nombre en la pestaña ' + nombre + '.');
      });
    });

    var sh = byName[p.hoja];
    if (!sh) throw new Error('No encuentro la pestaña ' + p.hoja + '.');
    var last = sh.getLastRow();

    // Primera fila vacía (columna Tarea) dentro de lo ya usado.
    var row = 0;
    var colA = sh.getRange(1, 1, last, 1).getValues();
    for (var i = 1; i < colA.length; i++) {
      if (!String(colA[i][0]).trim()) { row = i + 1; break; }
    }
    if (!row) {
      row = last + 1;
      if (row > sh.getMaxRows()) sh.insertRowAfter(sh.getMaxRows());
      try {
        sh.getRange(last, 1, 1, 8).copyTo(sh.getRange(row, 1, 1, 8));
      } catch (e) {
        // si no deja copiar el formato, al menos la fórmula de "Dias restantes"
        sh.getRange(last, 4).copyTo(sh.getRange(row, 4), SpreadsheetApp.CopyPasteType.PASTE_FORMULA, false);
      }
      sh.getRange(row, 1, 1, 3).clearContent();
      sh.getRange(row, 5, 1, 4).clearContent();
    }

    // Si la fila no trae la fórmula de "Dias restantes", copiar la última que exista.
    if (!sh.getRange(row, 4).getFormula()) {
      var forms = sh.getRange(1, 4, Math.max(last, 2), 1).getFormulas();
      for (var j = forms.length - 1; j >= 1; j--) {
        if (forms[j][0]) {
          sh.getRange(j + 1, 4).copyTo(sh.getRange(row, 4), SpreadsheetApp.CopyPasteType.PASTE_FORMULA, false);
          break;
        }
      }
    }

    sh.getRange(row, 1, 1, 3).setValues([[seguro_(tarea), estado, seguro_(responsables)]]);
    sh.getRange(row, 5, 1, 2).setValues([[prioridad, locales]]);
    if (fecha) escribirFecha_(sh.getRange(row, 7), fecha);
    sh.getRange(row, 8).setValue(seguro_(notas));
    var campos = {anota: {u: actor, x: ['Creó el pendiente']}};
    if (hora) campos.h = hora;
    if (lista.length) campos.c = lista;
    if (horaFin) campos.hf = horaFin;
    if (inicio) campos.ini = inicio;
    if (p.repite) campos.rec = p.repite;
    if (etiquetas.length) campos.tags = etiquetas;
    if (bloqueo) campos.blq = bloqueo;
    try {
      guardarExtra_(tarea, campos);
    } catch (errExtra) {
      throw new Error('El pendiente se guardó, pero no pude guardar los datos extra (hora, checklist, etiquetas…): ' + errExtra.message);
    }
    SpreadsheetApp.flush();
    return {hoja: p.hoja, fila: row};
  } finally {
    lock.releaseLock();
  }
}

/**
 * Cambia campos de un pendiente que ya existe.
 * p = {original, actor, cambios: {tarea?, estado?, prioridad?, responsables?: [..], locales?: [..],
 *      fecha?: 'yyyy-mm-dd' o '', notas?, hora?, horaFin?, inicio?, repite?, etiquetas?, bloqueo?, checklist?}}
 * Solo se escriben los campos que vienen en "cambios". Si la tarea está repetida en varias
 * pestañas, se actualizan todas las copias. Si la tarea se repite y se marca Completada, en vez de
 * quedar cerrada se reprograma a su próxima fecha (y el checklist se reinicia).
 * La columna "Dias restantes" no se toca: su fórmula se recalcula sola.
 */
function actualizarPendiente(p) {
  p = p || {};
  var c = {};
  Object.keys(p.cambios || {}).forEach(function (k) { c[k] = p.cambios[k]; });
  var original = limpiar_(p.original, 200);
  var actor = limpiar_(p.actor, 20);
  if (!original) throw new Error('Falta la tarea que se quiere modificar.');
  if (!Object.keys(c).length) throw new Error('No hay cambios que guardar.');

  var nuevoNombre = null;
  if ('tarea' in c) {
    nuevoNombre = limpiar_(c.tarea, 200);
    if (!nuevoNombre) throw new Error('El nombre de la tarea no puede quedar vacío.');
  }
  var responsables = null;
  if ('responsables' in c) {
    responsables = (c.responsables || []).map(function (r) { return limpiar_(r, 40); })
      .filter(Boolean).slice(0, 6).join(', ');
    if (!responsables) throw new Error('Indica al menos un responsable.');
  }
  var notas = null;
  if ('notas' in c) notas = limpiarNotas_(c.notas);
  var campos = {};
  if ('hora' in c) campos.h = horaValida_(c.hora);
  if ('checklist' in c) campos.c = limpiarLista_(c.checklist);
  if ('horaFin' in c) campos.hf = horaValida_(c.horaFin);
  if ('inicio' in c) campos.ini = isoValido_(c.inicio);
  if ('repite' in c) {
    if (c.repite && RECS.indexOf(c.repite) < 0) throw new Error('Repetición no válida.');
    campos.rec = c.repite || '';
  }
  if ('etiquetas' in c) campos.tags = limpiarTags_(c.etiquetas);
  if ('bloqueo' in c) campos.blq = limpiarBloqueo_(c.bloqueo);   // null = quitar

  if ('estado' in c) {
    var existe = Object.keys(PESTANAS).some(function (n) { return PESTANAS[n].estados.indexOf(c.estado) >= 0; });
    if (!existe) throw new Error('Estado no válido.');
  }
  if ('prioridad' in c) {
    var existeP = Object.keys(PESTANAS).some(function (n) { return PESTANAS[n].prioridades.indexOf(c.prioridad) >= 0; });
    if (!existeP) throw new Error('Prioridad no válida.');
  }

  var ss = SpreadsheetApp.getActiveSpreadsheet();
  var tz = ss.getSpreadsheetTimeZone();
  var hayFecha = 'fecha' in c;
  var fecha = null;
  if (hayFecha && c.fecha) {
    isoValido_(c.fecha);
    fecha = Utilities.parseDate(String(c.fecha), tz, 'yyyy-MM-dd');
  }

  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(20000)) throw new Error('La hoja está ocupada, intenta de nuevo en un momento.');
  try {
    var byName = hojasPorNombre_();
    var clave = clave_(original);
    var coincidencias = [];
    var tomadas = {};   // nombres ya usados por otras tareas, para no duplicar al renombrar
    Object.keys(PESTANAS).forEach(function (nombre) {
      var sh = byName[nombre];
      if (!sh || sh.getLastRow() < 2) return;
      sh.getRange(2, 1, sh.getLastRow() - 1, 1).getValues().forEach(function (f, i) {
        var k = clave_(f[0]);
        if (!k) return;
        if (k === clave) coincidencias.push({nombre: nombre, sh: sh, fila: i + 2});
        else tomadas[k] = nombre;
      });
    });
    if (!coincidencias.length) {
      throw new Error('No encontré esa tarea; puede que alguien la haya cambiado. Actualiza el panel.');
    }
    if (nuevoNombre !== null && clave_(nuevoNombre) !== clave && tomadas[clave_(nuevoNombre)]) {
      throw new Error('Ya existe una tarea con ese nombre en la pestaña ' + tomadas[clave_(nuevoNombre)] + '.');
    }

    // Valores actuales (de la primera copia), para el historial y para repetir.
    var prim = coincidencias[0];
    var antes = prim.sh.getRange(prim.fila, 1, 1, 8).getDisplayValues()[0];
    var extraAct = filaExtra_(hojaExtra_(false) || {getLastRow: function () { return 0; }}, clave);
    var anota = [];
    var nota = function (t) { anota.push(t); };
    var reprogramada = '';

    // Tarea repetitiva marcada como completada: se reprograma en vez de cerrarse.
    var recActual = 'rec' in campos ? campos.rec : (extraAct.d && extraAct.d.rec) || '';
    if (c.estado === 'Completada' && recActual && String(antes[1]) !== 'Completada') {
      var base = fecha || parseTexto_(antes[6]) || new Date();
      var hoy = new Date(); hoy = new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate());
      var prox = proximaFecha_(new Date(base.getFullYear(), base.getMonth(), base.getDate()), recActual, hoy);
      c.estado = 'No iniciada';
      hayFecha = true; fecha = prox;
      reprogramada = isoDe_(prox);
      var listaBase = 'c' in campos ? campos.c : (extraAct.c || []);
      campos.c = listaBase.map(function (x) { var o = {t: x.t, ok: false}; if (x.f) o.f = x.f; return o; });
      var ini0 = 'ini' in campos ? campos.ini : (extraAct.d && extraAct.d.ini) || '';
      var f0 = parseTexto_(antes[6]);
      if (ini0 && f0) {
        var delta = Math.round((prox - new Date(f0.getFullYear(), f0.getMonth(), f0.getDate())) / 86400000);
        campos.ini = isoDe_(sumarDias_(parseTexto_(ini0), delta));
      }
      nota('Completó la tarea; se reprogramó para el ' + prox.getDate() + '/' + (prox.getMonth() + 1) + '/' + prox.getFullYear());
    }
    if ('estado' in c && !reprogramada && String(antes[1]) !== c.estado) nota('Estado: ' + (antes[1] || 'sin estado') + ' → ' + c.estado);
    if ('prioridad' in c && String(antes[4]) !== c.prioridad) nota('Prioridad: ' + (antes[4] || '—') + ' → ' + c.prioridad);
    if (responsables !== null && String(antes[2]) !== responsables) nota('Responsables: ' + (antes[2] || '—') + ' → ' + responsables);
    if (hayFecha && !reprogramada) {
      var nf = fecha ? fecha.getDate() + '/' + (fecha.getMonth() + 1) + '/' + fecha.getFullYear() : 'sin fecha';
      var af = parseTexto_(antes[6]);
      var aft = af ? af.getDate() + '/' + (af.getMonth() + 1) + '/' + af.getFullYear() : 'sin fecha';
      if (nf !== aft) nota('Fecha: ' + aft + ' → ' + nf);
    }
    if ('h' in campos && campos.h !== (extraAct.h || '')) nota('Hora: ' + (extraAct.h || 'sin hora') + ' → ' + (campos.h || 'sin hora'));
    if (nuevoNombre !== null && clave_(nuevoNombre) !== clave) nota('Renombró la tarea (antes: «' + original + '»)');
    if (campos.blq) nota('Bloqueada: ' + campos.blq.m + (campos.blq.q ? ' (desbloquea: ' + campos.blq.q + ')' : '') + (campos.blq.d ? ' (espera: ' + campos.blq.d + ')' : ''));
    if ('rec' in campos && (campos.rec || '') !== ((extraAct.d && extraAct.d.rec) || '')) nota(campos.rec ? 'Se repite: ' + campos.rec : 'Dejó de repetirse');

    var hojas = [], avisos = [];
    coincidencias.forEach(function (m) {
     try {
      var cfg = PESTANAS[m.nombre];
      var sh = m.sh;
      if (nuevoNombre !== null) sh.getRange(m.fila, 1).setValue(seguro_(nuevoNombre));
      if ('estado' in c) {
        if (cfg.estados.indexOf(c.estado) >= 0) sh.getRange(m.fila, 2).setValue(c.estado);
        else avisos.push('El estado no se cambió en ' + m.nombre + ' (esa pestaña no tiene «' + c.estado + '»).');
      }
      if (responsables !== null) sh.getRange(m.fila, 3).setValue(seguro_(responsables));
      if ('prioridad' in c) {
        if (cfg.prioridades.indexOf(c.prioridad) >= 0) sh.getRange(m.fila, 5).setValue(c.prioridad);
        else avisos.push('La prioridad no se cambió en ' + m.nombre + ' (esa pestaña no tiene «' + c.prioridad + '»).');
      }
      if ('locales' in c) {
        sh.getRange(m.fila, 6).setValue((c.locales || []).filter(function (l) { return cfg.locales.indexOf(l) >= 0; }).join(', '));
      }
      if (hayFecha) {
        var g = sh.getRange(m.fila, 7);
        if (fecha) { escribirFecha_(g, fecha); } else { g.clearContent(); }
      }
      if (notas !== null) sh.getRange(m.fila, 8).setValue(seguro_(notas));
      hojas.push(m.nombre);
     } catch (err) {
      throw new Error(err.message + ' (pestaña ' + m.nombre + ', fila ' + m.fila + ')');
     }
    });
    if (nuevoNombre !== null && clave_(nuevoNombre) !== clave) {
      try { renombrarExtra_(original, nuevoNombre); } catch (errR) { avisos.push('No pude mover los datos extra al nuevo nombre.'); }
    }
    // El bloqueo solo vale mientras la tarea esté bloqueada.
    var estadoFinal = 'estado' in c ? c.estado : String(antes[1]);
    if (estadoFinal !== 'Bloqueada' && ((extraAct.d && extraAct.d.blq) || campos.blq)) campos.blq = null;
    if (anota.length) campos.anota = {u: actor, x: anota};
    if (Object.keys(campos).length) {
      try {
        guardarExtra_(nuevoNombre !== null ? nuevoNombre : original, campos);
      } catch (errExtra) {
        throw new Error('Los demás cambios se guardaron, pero no pude guardar los datos extra: ' + errExtra.message);
      }
    }
    SpreadsheetApp.flush();
    var res = {hojas: hojas, avisos: avisos};
    if (reprogramada) res.reprogramada = reprogramada;
    return res;
  } finally {
    lock.releaseLock();
  }
}

// ---------- Comentarios ----------
function agregarComentario(p) {
  p = p || {};
  var tarea = limpiar_(p.tarea, 200);
  var texto = String(p.texto == null ? '' : p.texto).replace(/\s+/g, ' ').trim().slice(0, 500);
  if (!tarea) throw new Error('Falta la tarea.');
  if (!texto) throw new Error('Escribe el comentario.');
  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(20000)) throw new Error('La hoja está ocupada, intenta de nuevo en un momento.');
  try {
    var clave = clave_(tarea);
    var existe = false;
    Object.keys(PESTANAS).forEach(function (n) {
      var sh = hojasPorNombre_()[n];
      if (!sh || sh.getLastRow() < 2) return;
      sh.getRange(2, 1, sh.getLastRow() - 1, 1).getValues().forEach(function (f) { if (clave_(f[0]) === clave) existe = true; });
    });
    if (!existe) throw new Error('No encontré esa tarea. Actualiza el panel.');
    var act = filaExtra_(hojaExtra_(true), clave);
    var com = ((act.d && act.d.com) || []).slice();
    var item = {u: limpiar_(p.autor, 20), t: texto, f: ahoraTxt_()};
    com.push(item);
    guardarExtra_(tarea, {com: com});
    SpreadsheetApp.flush();
    try { avisarMenciones_(tarea, texto, item.u); } catch (e) { /* un fallo de correo no debe perder el comentario */ }
    return item;
  } finally {
    lock.releaseLock();
  }
}

// Personas del personal nombradas con @ en un texto (por nombre completo; «@ana» no es «@anais»).
function mencionados_(texto) {
  var out = [];
  var m, re = /(^|\s)@([A-Za-zÁÉÍÓÚÑáéíóúñ]+)/g;
  while ((m = re.exec(String(texto || ''))) !== null) {
    var n = m[2].toLowerCase();
    personal_().forEach(function (q) { if (q.toLowerCase() === n && out.indexOf(q) < 0) out.push(q); });
  }
  return out;
}

// Manda un correo a quien fue mencionado (si tiene correo en los ajustes y no es quien escribe).
function avisarMenciones_(tarea, texto, autor) {
  var a = leerAjustes_();
  mencionados_(texto).forEach(function (q) {
    if (q === autor || !a.correos[q]) return;
    enviar_(a.correos[q], (autor || 'Alguien') + ' te mencionó en «' + tarea + '»',
      marco_('Te mencionaron', '<p style="margin:10px 0"><b>' + esc_(tarea) + '</b></p><p style="background:#F3F4F6;border-radius:8px;padding:10px 12px;margin:0">' + esc_(texto) + '</p>'));
  });
}

function borrarComentario(p) {
  p = p || {};
  var tarea = limpiar_(p.tarea, 200);
  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(20000)) throw new Error('La hoja está ocupada, intenta de nuevo en un momento.');
  try {
    var sh = hojaExtra_(false);
    if (!sh) return false;
    var act = filaExtra_(sh, clave_(tarea));
    var antes = (act.d && act.d.com) || [];
    var com = antes.filter(function (x) { return !(x.f === p.f && x.u === limpiar_(p.u, 20) && x.t === String(p.t || '')); });
    if (com.length === antes.length) return false;
    guardarExtra_(tarea, {com: com});
    SpreadsheetApp.flush();
    return true;
  } finally {
    lock.releaseLock();
  }
}

// ---------- Ajustes, recordatorios y resumen semanal por correo ----------
var CLAVE_AJUSTES = 'panel_ajustes_v1';
var AJUSTES_BASE = {correos: {Mateo: '', Joss: ''}, diario: false, aviso: false, semanal: false, hora: 7, dia: 1, horaSemanal: 7};
// dia: 0 = domingo … 6 = sábado (como Date.getDay()).
var DIAS_SEMANA = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];

function horaDe_(v, defecto) {
  var h = parseInt(v, 10);
  return h >= 0 && h <= 23 ? h : defecto;
}

function leerAjustes_() {
  var a = {};
  try { a = JSON.parse(PropertiesService.getScriptProperties().getProperty(CLAVE_AJUSTES) || '{}'); } catch (e) { a = {}; }
  var o = {correos: {}, diario: !!a.diario, aviso: !!a.aviso, semanal: !!a.semanal, hora: horaDe_(a.hora, 7)};
  o.horaSemanal = horaDe_(a.horaSemanal, o.hora);
  var d = parseInt(a.dia, 10);
  o.dia = d >= 0 && d <= 6 ? d : 1;
  personal_().forEach(function (n) { o.correos[n] = String((a.correos && a.correos[n]) || ''); });
  return o;
}

function triggersPanel_() {
  var nombres = ['panelRecordatorioDiario', 'panelRecordatorioHora', 'panelResumenSemanal'];
  return ScriptApp.getProjectTriggers().filter(function (t) { return nombres.indexOf(t.getHandlerFunction()) >= 0; });
}

function leerAjustes() {
  var act = {};
  try { act = Session.getActiveUser().getEmail() || ''; } catch (e) { act = ''; }
  var trig = {};
  try { triggersPanel_().forEach(function (t) { trig[t.getHandlerFunction()] = true; }); } catch (e2) { trig = {}; }
  return {ajustes: leerAjustes_(), activos: trig, yo: act, personal: personal_()};
}

/**
 * Guarda los ajustes y (re)crea los disparadores de tiempo.
 * a = {correos: {<nombre>: correo}, diario, aviso, semanal, hora}
 */
function guardarAjustes(a) {
  a = a || {};
  var previo = leerAjustes_();
  var o = {correos: {}, diario: !!a.diario, aviso: !!a.aviso, semanal: !!a.semanal, hora: 7};
  // El panel web no manda el día ni la hora del resumen: se conservan los que había.
  var d = parseInt(a.dia, 10);
  o.dia = d >= 0 && d <= 6 ? d : previo.dia;
  o.horaSemanal = horaDe_(a.horaSemanal, previo.horaSemanal);
  personal_().forEach(function (n) {
    var v = String((a.correos && a.correos[n]) || '').trim();
    if (v && !/^[^\s@,;]+@[^\s@,;]+\.[^\s@,;]+$/.test(v)) throw new Error('El correo de ' + n + ' no es válido.');
    o.correos[n] = v;
  });
  var h = parseInt(a.hora, 10);
  if (h >= 0 && h <= 23) o.hora = h;
  if ((o.diario || o.aviso || o.semanal) && !Object.keys(o.correos).some(function (n) { return o.correos[n]; })) {
    throw new Error('Escribe al menos un correo para activar los avisos.');
  }
  PropertiesService.getScriptProperties().setProperty(CLAVE_AJUSTES, JSON.stringify(o));
  triggersPanel_().forEach(function (t) { ScriptApp.deleteTrigger(t); });
  if (o.diario) ScriptApp.newTrigger('panelRecordatorioDiario').timeBased().everyDays(1).atHour(o.hora).create();
  if (o.aviso) ScriptApp.newTrigger('panelRecordatorioHora').timeBased().everyMinutes(30).create();
  if (o.semanal) ScriptApp.newTrigger('panelResumenSemanal').timeBased().onWeekDay(ScriptApp.WeekDay[DIAS_SEMANA[o.dia]]).atHour(o.horaSemanal).create();
  return leerAjustes();
}

function nombres_(s) {
  return String(s || '').split(/[,;]/).map(function (x) { return x.trim(); }).filter(Boolean);
}

function esNombre_(n, quien) { return n.toLowerCase().indexOf(quien.toLowerCase()) === 0; }

// Todas las tareas, una vez por nombre (orden EQUIPO, MATEO, JOSS), con sus extras.
function leerTareas_() {
  var byName = hojasPorNombre_(), vistos = {}, out = [], ex = leerExtras_();
  ordenPestanas_().forEach(function (n) {
    var sh = byName[n];
    if (!sh || sh.getLastRow() < 2) return;
    sh.getRange(2, 1, sh.getLastRow() - 1, 8).getDisplayValues().forEach(function (f) {
      var k = clave_(f[0]);
      if (!k || vistos[k]) return;
      vistos[k] = 1;
      var e = ex[k] || {};
      out.push({
        tarea: String(f[0]).trim(), clave: k, estado: String(f[1] || ''), resp: nombres_(f[2]), prioridad: f[4], local: f[5],
        fecha: parseTexto_(f[6]), notas: f[7], hora: e.h || '', hf: e.hf || '', tab: n, his: e.his || []
      });
    });
  });
  return out;
}

function abierta_(t) { return !!t.estado && t.estado.toLowerCase() !== 'completada'; }

// ¿La tarea es de esa persona? Si hay varias del personal, cuenta para todas; si no hay ninguna, por pestaña.
function involucra_(t, quien) {
  var ps = personasDe_(t.resp);
  if (ps.length) return ps.indexOf(quien) >= 0;
  if (t.tab === HOJA_EQUIPO) return true;
  return t.tab === tabDe_(quien);
}

function hoyLocal_() { var d = new Date(); return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }

function fmtCorta_(d) { return d.getDate() + '/' + (d.getMonth() + 1); }

function esc_(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return {'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;'}[c]; }); }

function lineaTarea_(t) {
  var q = [];
  if (t.fecha) q.push(fmtCorta_(t.fecha));
  if (t.hora) q.push(t.hora + (t.hf ? '–' + t.hf : ''));
  if (t.prioridad) q.push(t.prioridad);
  if (t.local) q.push(t.local);
  return '<li style="margin:4px 0"><b>' + esc_(t.tarea) + '</b>' + (q.length ? ' <span style="color:#6B7280">· ' + esc_(q.join(' · ')) + '</span>' : '') + '</li>';
}

var DIAS_ESTANCADA = 7;

// Abierta (con estado distinto de «No iniciada») sin ningún cambio en el historial desde hace N días.
function estancada_(t, hoy) {
  if (!abierta_(t) || /^no iniciada$/i.test(t.estado) || !t.his || !t.his.length) return false;
  var f = parseTexto_(String(t.his[t.his.length - 1].f || '').slice(0, 10));
  return !!f && Math.floor((hoy - f) / 86400000) >= DIAS_ESTANCADA;
}

function bloque_(titulo, lista, color) {
  if (!lista.length) return '';
  return '<h3 style="margin:18px 0 6px;font-size:14px;color:' + color + '">' + esc_(titulo) + ' (' + lista.length + ')</h3><ul style="margin:0;padding-left:18px">' + lista.map(lineaTarea_).join('') + '</ul>';
}

function marco_(titulo, cuerpo) {
  var url = '';
  try { url = ScriptApp.getService().getUrl() || ''; } catch (e) { url = ''; }
  return '<div style="font-family:Arial,Helvetica,sans-serif;max-width:560px;margin:0 auto;color:#111827">' +
    '<h2 style="font-size:18px;margin:0 0 4px">' + esc_(titulo) + '</h2>' + cuerpo +
    (url ? '<p style="margin-top:22px"><a href="' + esc_(url) + '" style="background:#111827;color:#fff;padding:9px 16px;border-radius:8px;text-decoration:none;font-size:13px">Abrir el panel</a></p>' : '') +
    '<p style="color:#9CA3AF;font-size:11px;margin-top:18px">Aviso automático del Panel de Pendientes.</p></div>';
}

function enviar_(para, asunto, html) {
  MailApp.sendEmail({to: para, subject: asunto, htmlBody: html, name: 'Panel de Pendientes'});
}

// Disparador diario: vencidas, de hoy y de mañana para cada persona.
function panelRecordatorioDiario() {
  var a = leerAjustes_();
  if (!a.diario) return 0;
  var hoy = hoyLocal_(), man = sumarDias_(hoy, 1), tareas = leerTareas_(), env = 0;
  personal_().forEach(function (q) {
    var to = a.correos[q];
    if (!to) return;
    var mias = tareas.filter(function (t) { return abierta_(t) && t.fecha && involucra_(t, q); });
    var venc = mias.filter(function (t) { return t.fecha < hoy; });
    var hoyL = mias.filter(function (t) { return t.fecha.getTime() === hoy.getTime(); }).sort(function (x, y) { return (x.hora || '99') < (y.hora || '99') ? -1 : 1; });
    var manL = mias.filter(function (t) { return t.fecha.getTime() === man.getTime(); });
    var estan = tareas.filter(function (t) { return involucra_(t, q) && estancada_(t, hoy) && !(t.fecha && t.fecha < hoy); });
    if (!venc.length && !hoyL.length && !manL.length && !estan.length) return;
    var cuerpo = bloque_('Vencidas', venc, '#DC2626') + bloque_('Hoy', hoyL, '#1E4FBF') + bloque_('Mañana', manL, '#5B34C4') +
      bloque_('Sin movimiento hace ' + DIAS_ESTANCADA + '+ días', estan, '#B45309');
    enviar_(to, 'Tus pendientes de hoy (' + hoyL.length + ') · ' + venc.length + ' vencidas', marco_('Buen día, ' + q, cuerpo));
    env++;
  });
  return env;
}

// Disparador cada 30 min: avisa de lo que empieza en la próxima hora (una sola vez por tarea).
function panelRecordatorioHora() {
  var a = leerAjustes_();
  if (!a.aviso) return 0;
  var ahora = new Date(), hoy = hoyLocal_(), tareas = leerTareas_(), env = 0;
  var props = PropertiesService.getScriptProperties(), enviados = {};
  try { enviados = JSON.parse(props.getProperty('panel_enviados_v1') || '{}'); } catch (e) { enviados = {}; }
  var hoyTxt = isoDe_(hoy);
  Object.keys(enviados).forEach(function (k) { if (enviados[k] !== hoyTxt) delete enviados[k]; });
  tareas.forEach(function (t) {
    if (!abierta_(t) || !t.fecha || !t.hora || t.fecha.getTime() !== hoy.getTime()) return;
    var hh = t.hora.split(':'), ini = new Date(hoy.getFullYear(), hoy.getMonth(), hoy.getDate(), +hh[0], +hh[1]);
    var falta = (ini - ahora) / 60000;
    if (falta <= 0 || falta > 60) return;
    var id = t.clave + '|' + t.hora;
    if (enviados[id]) return;
    personal_().forEach(function (q) {
      if (!a.correos[q] || !involucra_(t, q)) return;
      enviar_(a.correos[q], 'En ' + Math.round(falta) + ' min: ' + t.tarea, marco_('Empieza pronto', '<p style="margin:8px 0"><b>' + esc_(t.tarea) + '</b><br>' + esc_(t.hora) + (t.hf ? '–' + esc_(t.hf) : '') + (t.local ? ' · ' + esc_(t.local) : '') + '</p>' + (t.notas ? '<p style="color:#6B7280">' + esc_(t.notas) + '</p>' : '')));
      env++;
    });
    enviados[id] = hoyTxt;
  });
  props.setProperty('panel_enviados_v1', JSON.stringify(enviados));
  return env;
}

// Disparador semanal (el día elegido en Ajustes): qué se completó, qué está atrasado y qué viene.
function panelResumenSemanal() {
  return resumenSemanal_(false);
}

// Botón "Enviar ahora" de la app: manda el resumen aunque el envío automático esté apagado.
function enviarResumenSemanal() {
  var env = resumenSemanal_(true);
  if (!env) throw new Error('Primero escribe y guarda al menos un correo.');
  return {enviados: env};
}

function resumenSemanal_(forzar) {
  var a = leerAjustes_();
  if (!a.semanal && !forzar) return 0;
  var hoy = hoyLocal_(), prox = sumarDias_(hoy, 7), tareas = leerTareas_(), env = 0;
  var desde = Utilities.formatDate(sumarDias_(hoy, -7), Session.getScriptTimeZone(), "yyyy-MM-dd'T'00:00");
  personal_().forEach(function (q) {
    var to = a.correos[q];
    if (!to) return;
    var mias = tareas.filter(function (t) { return involucra_(t, q); });
    var abiertas = mias.filter(abierta_);
    var venc = abiertas.filter(function (t) { return t.fecha && t.fecha < hoy; });
    var vienen = abiertas.filter(function (t) { return t.fecha && t.fecha >= hoy && t.fecha < prox; }).sort(function (x, y) { return x.fecha - y.fecha; });
    var hechas = mias.filter(function (t) {
      return (t.his || []).some(function (h) { return String(h.f || '') >= desde && /→ Completada|Completó/.test(String(h.x || '')); });
    });
    var sinFecha = abiertas.filter(function (t) { return !t.fecha; });
    var cuerpo = '<p style="color:#6B7280;margin:4px 0 0">' + hechas.length + ' completadas en los últimos 7 días · ' + venc.length + ' atrasadas · ' +
      vienen.length + ' para los próximos 7 días · ' + sinFecha.length + ' sin fecha</p>' +
      bloque_('Completadas', hechas, '#15803D') + bloque_('Atrasadas', venc, '#DC2626') +
      bloque_('Pendientes para esta semana', vienen, '#1E4FBF') + bloque_('Abiertas sin fecha', sinFecha, '#6B7280');
    enviar_(to, 'Tu semana: ' + hechas.length + ' completadas, ' + venc.length + ' atrasadas, ' + vienen.length + ' por hacer',
      marco_('Resumen semanal, ' + q, cuerpo));
    env++;
  });
  return env;
}

// Botón "Enviar prueba": manda el resumen del día a los correos configurados, sin importar los interruptores.
function enviarPrueba() {
  var a = leerAjustes_(), hoy = hoyLocal_(), tareas = leerTareas_(), env = [];
  personal_().forEach(function (q) {
    if (!a.correos[q]) return;
    var mias = tareas.filter(function (t) { return abierta_(t) && t.fecha && involucra_(t, q); });
    var venc = mias.filter(function (t) { return t.fecha < hoy; });
    var prox = mias.filter(function (t) { return t.fecha >= hoy; }).sort(function (x, y) { return x.fecha - y.fecha; }).slice(0, 8);
    enviar_(a.correos[q], 'Prueba del Panel de Pendientes', marco_('Correo de prueba, ' + q, '<p>Así se verán tus avisos.</p>' + bloque_('Vencidas', venc, '#DC2626') + bloque_('Próximas', prox, '#1E4FBF')));
    env.push(q);
  });
  if (!env.length) throw new Error('Primero escribe y guarda al menos un correo.');
  return env;
}

// ---------- Sincronizar con Google Calendar ----------
// Crea/actualiza/borra eventos de MI calendario para las tareas abiertas con fecha de la persona.
// Cada evento lleva una etiqueta interna con el nombre de la tarea para reconocerlo después.
function sincronizarCalendario(quien) {
  quien = personal_().indexOf(quien) >= 0 ? quien : 'Mateo';
  var cal = CalendarApp.getDefaultCalendar();
  var hoy = hoyLocal_(), desde = sumarDias_(hoy, -30), hasta = sumarDias_(hoy, 180);
  var deseadas = {};
  leerTareas_().forEach(function (t) {
    if (abierta_(t) && t.fecha && t.fecha >= desde && t.fecha <= hasta && involucra_(t, quien)) deseadas[t.clave] = t;
  });
  var existentes = {}, borrados = 0, creados = 0, actualizados = 0;
  cal.getEvents(desde, sumarDias_(hasta, 1)).forEach(function (ev) {
    var k = '';
    try { k = ev.getTag('panelClave') || ''; } catch (e) { k = ''; }
    if (!k) return;
    if (!deseadas[k] || existentes[k]) { ev.deleteEvent(); borrados++; return; }
    existentes[k] = ev;
  });
  Object.keys(deseadas).forEach(function (k) {
    var t = deseadas[k], d = t.fecha;
    var desc = ['Estado: ' + (t.estado || '—'), t.prioridad ? 'Prioridad: ' + t.prioridad : '', t.local ? 'Local: ' + t.local : '', t.notas || '', 'Panel de Pendientes']
      .filter(Boolean).join('\n');
    var ini = null, fin = null;
    if (t.hora) {
      var h = t.hora.split(':');
      ini = new Date(d.getFullYear(), d.getMonth(), d.getDate(), +h[0], +h[1]);
      if (t.hf) { var g = t.hf.split(':'); fin = new Date(d.getFullYear(), d.getMonth(), d.getDate(), +g[0], +g[1]); }
      else fin = new Date(ini.getTime() + 3600000);
    }
    var ev = existentes[k];
    if (ev && (ev.isAllDayEvent() === !!t.hora)) { ev.deleteEvent(); ev = null; borrados++; }
    if (!ev) {
      ev = ini ? cal.createEvent(t.tarea, ini, fin, {description: desc}) : cal.createAllDayEvent(t.tarea, d, {description: desc});
      ev.setTag('panelClave', k);
      creados++;
      return;
    }
    var cambio = false;
    if (ev.getTitle() !== t.tarea) { ev.setTitle(t.tarea); cambio = true; }
    if (ev.getDescription() !== desc) { ev.setDescription(desc); cambio = true; }
    if (ini) {
      if (ev.getStartTime().getTime() !== ini.getTime() || ev.getEndTime().getTime() !== fin.getTime()) { ev.setTime(ini, fin); cambio = true; }
    } else if (ev.getAllDayStartDate().getTime() !== d.getTime()) { ev.setAllDayDate(d); cambio = true; }
    if (cambio) actualizados++;
  });
  return {creados: creados, actualizados: actualizados, borrados: borrados, total: Object.keys(deseadas).length};
}

// Quita del calendario todos los eventos que creó el panel.
function quitarDelCalendario() {
  var cal = CalendarApp.getDefaultCalendar(), hoy = hoyLocal_(), n = 0;
  cal.getEvents(sumarDias_(hoy, -30), sumarDias_(hoy, 181)).forEach(function (ev) {
    var k = '';
    try { k = ev.getTag('panelClave') || ''; } catch (e) { k = ''; }
    if (k) { ev.deleteEvent(); n++; }
  });
  return {borrados: n};
}

// Menú en la hoja (por si prefieres activar los avisos desde ahí).
function onOpen() {
  try {
    SpreadsheetApp.getUi().createMenu('Panel de Pendientes')
      .addItem('Enviar correo de prueba', 'enviarPrueba')
      .addToUi();
  } catch (e) { /* sin interfaz */ }
}

// ---------- API JSON para apps externas (Flutter) ----------
// 1) Ejecuta UNA VEZ crearTokenApi() desde el editor y copia el token del registro (Ver > Registros).
// 2) Implementar > Nueva versión. El enlace /exec recibe POST con JSON:
//    {"token":"...","accion":"leer" | "agregar" | "actualizar" | "comentar" | "borrarComentario" | "agregarPersona" |
//     "quitarPersona" | "guardarOpciones" | "leerAjustes" | "guardarAjustes" | "enviarResumenSemanal", "datos":{...}}
//    "datos" es el mismo objeto que usa el panel (agregarPendiente, actualizarPendiente, etc.).
var CLAVE_TOKEN_API = 'panel_api_token_v1';

function crearTokenApi() {
  var t = Utilities.getUuid().replace(/-/g, '') + Utilities.getUuid().replace(/-/g, '');
  PropertiesService.getScriptProperties().setProperty(CLAVE_TOKEN_API, t);
  Logger.log('TOKEN DE LA API (guárdalo en tu app, no lo compartas): ' + t);
  return t;
}

function respuestaJson_(obj) {
  return ContentService.createTextOutput(JSON.stringify(obj)).setMimeType(ContentService.MimeType.JSON);
}

function tokenOk_(recibido) {
  var real = PropertiesService.getScriptProperties().getProperty(CLAVE_TOKEN_API) || '';
  recibido = String(recibido || '');
  if (!real || recibido.length !== real.length) return false;
  var d = 0;
  for (var i = 0; i < real.length; i++) d |= real.charCodeAt(i) ^ recibido.charCodeAt(i);
  return d === 0;
}

function apiLeer_() {
  var tareas = leerTareas_().map(function (t) {
    var e = leerExtrasCache_[t.clave] || {};
    return {
      tarea: t.tarea, estado: t.estado, responsables: t.resp, prioridad: t.prioridad, local: t.local,
      fecha: t.fecha ? isoDe_(t.fecha) : '', hora: t.hora, horaFin: t.hf, notas: t.notas, hoja: t.tab,
      checklist: e.c || [], etiquetas: e.tags || [], comentarios: e.com || [],
      ultimoCambio: e.his && e.his.length ? String(e.his[e.his.length - 1].f || '').slice(0, 10) : '',
      bloqueo: e.blq ? {m: e.blq.m || '', q: e.blq.q || '', d: e.blq.d || ''} : null
    };
  });
  return {tareas: tareas, config: PESTANAS, opcionesExtra: opcionesExtra_(), personal: personal_(), hora: ahoraTxt_()};
}
var leerExtrasCache_ = {};

function doPost(e) {
  try {
    var cuerpo = JSON.parse((e && e.postData && e.postData.contents) || '{}');
    if (!tokenOk_(cuerpo.token)) return respuestaJson_({ok: false, error: 'No autorizado.'});
    var d = cuerpo.datos || {};
    var r;
    switch (cuerpo.accion) {
      case 'leer': leerExtrasCache_ = leerExtras_(); r = apiLeer_(); break;
      case 'agregar': r = agregarPendiente(d); break;
      case 'actualizar': r = actualizarPendiente(d); break;
      case 'comentar': r = agregarComentario(d); break;
      case 'borrarComentario': r = borrarComentario(d); break;
      case 'agregarPersona': r = agregarPersona(d); break;
      case 'quitarPersona': r = quitarPersona(d.nombre); break;
      case 'guardarOpciones': r = guardarOpciones(d); break;
      case 'leerAjustes': r = {ajustes: leerAjustes_(), personal: personal_()}; break;
      case 'guardarAjustes': guardarAjustes(d); r = {ajustes: leerAjustes_(), personal: personal_()}; break;
      case 'enviarResumenSemanal': r = enviarResumenSemanal(); break;
      default: throw new Error('Acción no válida.');
    }
    return respuestaJson_({ok: true, resultado: r});
  } catch (err) {
    return respuestaJson_({ok: false, error: String(err && err.message ? err.message : err)});
  }
}