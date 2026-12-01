/**
 * Panel de Pendientes — API para la app (web en Vercel y APK).
 * Se pega en el Apps Script de la hoja "Pendientes" (Extensiones > Apps Script) y se implementa como
 * aplicación web. La app habla con doPost (al final del archivo).
 *
 * Los datos viven en tres pestañas planas, como un CSV (texto, sin formato ni listas desplegables):
 *   PENDIENTES   una fila por pendiente, con un id que no cambia aunque se renombre
 *   COMENTARIOS  una fila por comentario (id, tareaId, autor, fecha, texto)
 *   HISTORIAL    una fila por cambio anotado (tareaId, usuario, fecha, texto)
 * La primera vez, migrarDatos_ las llena con lo que había en las pestañas por persona (MATEO, JOSS,
 * EQUIPO DINAMITA…) y PANEL_EXTRA. Esas pestañas no se tocan: quedan como respaldo.
 */

// Opciones con las que empezó el panel (las listas desplegables de la hoja). Solo sirven de punto de partida:
// desde la app (Ajustes → Opciones de los pendientes) se agregan, renombran, ordenan y quitan.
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
// Mateo y Joss son fijos. El "grupo" de cada pendiente (columna hoja) es el de su responsable del personal,
// EQUIPO DINAMITA si son varios. Ya no se crean pestañas por persona.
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

// "Mateo Torres" y "Mateo" cuentan como Mateo; "Anais" no cuenta como "Ana".
function coincideNombre_(responsable, persona) {
  var r = normNombre_(responsable), q = normNombre_(persona);
  return r === q || r.indexOf(q + ' ') === 0;
}

function personasDe_(responsables) {
  return personal_().filter(function (p) { return (responsables || []).some(function (r) { return coincideNombre_(r, p); }); });
}

// Una sola persona del personal -> su grupo; dos o más -> equipo; ninguna -> MATEO.
function hojaPara_(responsables) {
  var ps = personasDe_(responsables);
  if (ps.length >= 2) return HOJA_EQUIPO;
  return ps.length === 1 ? tabDe_(ps[0]) : 'MATEO';
}

/** Agrega una persona y guarda su correo (opcional). p = {nombre, correo?} */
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
  var extra = personasExtra_();
  extra.push(nombre);
  PropertiesService.getScriptProperties().setProperty(CLAVE_PERSONAL, JSON.stringify(extra));
  PESTANAS = construirPestanas_();
  if (correo) {
    var a = leerAjustes_();
    a.correos[nombre] = correo;
    PropertiesService.getScriptProperties().setProperty(CLAVE_AJUSTES, JSON.stringify(a));
  }
  return {personal: personal_(), hoja: tabDe_(nombre)};
}

/** Quita a una persona agregada (Mateo y Joss no se pueden quitar). Sus pendientes no se tocan. */
function quitarPersona(nombre) {
  nombre = String(nombre || '');
  var extra = personasExtra_();
  if (extra.indexOf(nombre) < 0) throw new Error('Esa persona no se puede quitar.');
  PropertiesService.getScriptProperties().setProperty(CLAVE_PERSONAL, JSON.stringify(extra.filter(function (n) { return n !== nombre; })));
  PESTANAS = construirPestanas_();
  return {personal: personal_(), hoja: tabDe_(nombre)};
}

// ---------- Opciones de los pendientes (estados, prioridades y locales) ----------
// Una sola lista de cada tipo, editable desde la app. Se guarda en las propiedades del script; mientras
// nadie la cambie, sale de PESTANAS_BASE y de lo agregado con la versión anterior.
var CLAVE_LISTAS = 'panel_opciones_v2';
var CLAVE_OPCIONES = 'panel_opciones_v1';   // versión anterior: solo las agregadas
var TIPOS_OPCION = ['estados', 'prioridades', 'locales'];
var MAX_OPCIONES = 40;
// El panel depende de estos estados (vencidas, bloqueos, tareas que se repiten, resumen semanal).
var ESTADOS_PROTEGIDOS = ['No iniciada', 'Bloqueada', 'Completada'];

function leerJson_(clave, defecto) {
  try { return JSON.parse(PropertiesService.getScriptProperties().getProperty(clave) || 'null') || defecto; } catch (e) { return defecto; }
}

function textos_(arr) {
  return Array.isArray(arr) ? arr.filter(function (x) { return typeof x === 'string' && x; }) : [];
}

function unirSinRepetir_() {
  var vistos = {}, out = [];
  Array.prototype.slice.call(arguments).forEach(function (lista) {
    lista.forEach(function (x) {
      var k = clave_(x);
      if (!vistos[k]) { vistos[k] = 1; out.push(x); }
    });
  });
  return out;
}

function listas_() {
  var guardadas = leerJson_(CLAVE_LISTAS, null);
  var r = {};
  if (guardadas) {
    TIPOS_OPCION.forEach(function (t) { r[t] = textos_(guardadas[t]); });
  } else {
    var antes = leerJson_(CLAVE_OPCIONES, {});
    TIPOS_OPCION.forEach(function (t) {
      r[t] = unirSinRepetir_(PESTANAS_BASE[HOJA_EQUIPO][t], PESTANAS_BASE.MATEO[t], PESTANAS_BASE.JOSS[t], textos_(antes[t]));
    });
  }
  r.estados = unirSinRepetir_(r.estados, ESTADOS_PROTEGIDOS);   // nunca faltan
  return r;
}

// La app agrupa por "pestaña" (MATEO, JOSS, EQUIPO DINAMITA, cada persona agregada); todas con las mismas listas.
function construirPestanas_() {
  var o = {}, l = listas_();
  var copia = function () { return {estados: l.estados.slice(), prioridades: l.prioridades.slice(), locales: l.locales.slice()}; };
  Object.keys(PESTANAS_BASE).forEach(function (k) { o[k] = copia(); });
  personasExtra_().forEach(function (n) { o[tabDe_(n)] = copia(); });
  return o;
}
var PESTANAS = construirPestanas_();

// Orden de las pestañas anteriores (para migrar): equipo, Mateo, Joss y luego el resto.
function ordenPestanas_() {
  return [HOJA_EQUIPO].concat(Object.keys(PESTANAS).filter(function (k) { return k !== HOJA_EQUIPO; }));
}

// Para la app 1.3.2 y anteriores, que solo quitaban lo "agregado": lo que no viene de la hoja original.
function opcionesExtra_() {
  var l = listas_(), r = {};
  TIPOS_OPCION.forEach(function (t) {
    var base = unirSinRepetir_(PESTANAS_BASE[HOJA_EQUIPO][t], PESTANAS_BASE.MATEO[t], PESTANAS_BASE.JOSS[t]).map(clave_);
    r[t] = l[t].filter(function (x) { return base.indexOf(clave_(x)) < 0; });
  });
  return r;
}

function limpiarOpcion_(x) {
  var v = limpiar_(x, 30);
  if (v && (/^[=+\-@]/.test(v) || /,/.test(v))) throw new Error('«' + v + '» no puede empezar con = + - @ ni llevar comas.');
  return v;
}

/**
 * Reemplaza las listas completas (en el orden en que se muestran) y, si se renombró algo, lo cambia también
 * en los pendientes que lo usan. o = {estados: [..], prioridades: [..], locales: [..],
 * renombrar: [{tipo: 'estados'|'prioridades'|'locales', de, a}]}.
 * Quitar una opción no cambia los pendientes que ya la usan.
 */
function guardarListas(o) {
  o = o || {};
  var r = {};
  TIPOS_OPCION.forEach(function (t) {
    r[t] = unirSinRepetir_((Array.isArray(o[t]) ? o[t] : []).map(limpiarOpcion_).filter(Boolean));
    if (!r[t].length) throw new Error('Tiene que quedar al menos una opción en ' + t + '.');
    if (r[t].length > MAX_OPCIONES) throw new Error('Máximo ' + MAX_OPCIONES + ' ' + t + '.');
  });
  var renombres = (Array.isArray(o.renombrar) ? o.renombrar : []).map(function (x) {
    var tipo = x && x.tipo, de = limpiar_(x && x.de, 30), a = limpiarOpcion_(x && x.a);
    if (TIPOS_OPCION.indexOf(tipo) < 0 || !de || !a) throw new Error('Cambio de nombre no válido.');
    if (tipo === 'estados' && ESTADOS_PROTEGIDOS.some(function (e) { return clave_(e) === clave_(de); })) {
      throw new Error('El estado «' + de + '» no se puede renombrar.');
    }
    return {tipo: tipo, de: de, a: a};
  });
  ESTADOS_PROTEGIDOS.forEach(function (e) {
    if (!r.estados.some(function (x) { return clave_(x) === clave_(e); })) throw new Error('El estado «' + e + '» no se puede quitar.');
  });
  return conLock_(function () {
    var cambiados = renombres.length ? renombrarEnPendientes_(renombres) : 0;
    PropertiesService.getScriptProperties().setProperty(CLAVE_LISTAS, JSON.stringify(r));
    PESTANAS = construirPestanas_();
    return {config: PESTANAS, listas: r, protegidas: ESTADOS_PROTEGIDOS, pendientesCambiados: cambiados, avisos: []};
  });
}

// Cambia el nombre de opciones en las columnas estado, prioridad y locales de PENDIENTES.
// Una lectura y, si algo cambió, una escritura. Devuelve cuántos pendientes cambiaron.
function renombrarEnPendientes_(renombres) {
  var sh = hojaPlana_(HOJA_DATOS, COLUMNAS), n = sh.getLastRow();
  if (n < 2) return 0;
  var rango = sh.getRange(2, 1, n - 1, COLUMNAS.length), valores = rango.getValues(), cambiados = 0;
  var columnas = {estados: COL.estado, prioridades: COL.prioridad, locales: COL.locales};
  valores.forEach(function (f) {
    var cambio = false;
    TIPOS_OPCION.forEach(function (tipo) {
      var mios = renombres.filter(function (x) { return x.tipo === tipo; });
      var antes = texto_(f[columnas[tipo]]);
      if (!mios.length || !antes) return;
      var partes = tipo === 'locales' ? nombres_(antes) : [antes];
      var nuevas = partes.map(function (v) {
        for (var j = 0; j < mios.length; j++) if (clave_(v) === clave_(mios[j].de)) return mios[j].a;
        return v;
      });
      var despues = unirSinRepetir_(nuevas).join(', ');
      if (despues !== partes.join(', ')) { f[columnas[tipo]] = despues; cambio = true; }
    });
    if (cambio) cambiados++;
  });
  if (cambiados) { rango.setNumberFormat('@'); rango.setValues(valores.map(function (f) { return f.map(texto_); })); }
  return cambiados;
}

/**
 * Versión anterior (app 1.3.2): o = {estados, prioridades, locales} con solo las opciones "agregadas".
 * Se conservan las de la hoja original y las agregadas pasan a ser las que manda la app.
 */
function guardarOpciones(o) {
  o = o || {};
  var l = listas_(), extra = opcionesExtra_(), nuevas = {};
  TIPOS_OPCION.forEach(function (t) {
    var quiere = textos_(o[t]).map(clave_);
    nuevas[t] = l[t].filter(function (x) { return extra[t].map(clave_).indexOf(clave_(x)) < 0 || quiere.indexOf(clave_(x)) >= 0; })
      .concat(textos_(o[t]));
  });
  var res = guardarListas(nuevas);
  return {config: res.config, opcionesExtra: opcionesExtra_()};
}

// ---------- Utilidades ----------
function limpiar_(s, max) {
  return String(s == null ? '' : s).replace(/\s+/g, ' ').trim().slice(0, max);
}

// Notas: se conservan los saltos de línea (sin líneas vacías de más).
function limpiarNotas_(s) {
  return String(s == null ? '' : s).replace(/\r/g, '').split('\n')
    .map(function (l) { return l.replace(/[ \t]+/g, ' ').trim(); }).join('\n')
    .replace(/\n{3,}/g, '\n\n').trim().slice(0, 2000);
}

// Un texto que empieza con = + - @ se guardaría como fórmula: se fuerza a texto (y texto_ lo quita al leer).
function seguro_(s) {
  return /^[=+\-@]/.test(s) ? "'" + s : s;
}

function clave_(s) {
  return String(s).toLowerCase().replace(/\s+/g, ' ').trim();
}

function nombres_(s) {
  return String(s || '').split(/[,;]/).map(function (x) { return x.trim(); }).filter(Boolean);
}

function nuevoId_() {
  return Utilities.getUuid().replace(/-/g, '').slice(0, 12);
}

function ahoraTxt_() {
  return Utilities.formatDate(new Date(), SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone(), "yyyy-MM-dd'T'HH:mm");
}

function conLock_(fn) {
  var lock = LockService.getDocumentLock();
  if (!lock.tryLock(20000)) throw new Error('La hoja está ocupada, intenta de nuevo en un momento.');
  try { return fn(); } finally { lock.releaseLock(); }
}

// ---------- Fechas, horas y repetición ----------
var RECS = ['diaria', 'laborables', 'semanal', 'quincenal', 'mensual'];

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

function fmtFecha_(iso) {
  var d = parseTexto_(iso);
  return d ? d.getDate() + '/' + (d.getMonth() + 1) + '/' + d.getFullYear() : 'sin fecha';
}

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

// ---------- Checklist, etiquetas, bloqueo ----------
var MAX_CHECK = 30;
var MAX_TAGS = 8;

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

// Las etiquetas se guardan separadas por comas: una etiqueta no puede llevar comas.
function limpiarTags_(arr) {
  if (!Array.isArray(arr)) return [];
  var vistos = {}, out = [];
  arr.forEach(function (t) {
    t = limpiar_(String(t == null ? '' : t).replace(/^#/, '').replace(/,/g, ' '), 24);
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

// ---------- Pestañas planas ----------
var HOJA_DATOS = 'PENDIENTES';
var HOJA_COMENTARIOS = 'COMENTARIOS';
var HOJA_HISTORIAL = 'HISTORIAL';
var COLUMNAS = ['id', 'tarea', 'estado', 'prioridad', 'responsables', 'locales', 'fecha', 'hora', 'horaFin', 'inicio',
  'repite', 'notas', 'etiquetas', 'checklist', 'bloqueo', 'hoja', 'creado', 'actualizado'];
var COL = {};
COLUMNAS.forEach(function (c, i) { COL[c] = i; });
var COLS_COMENTARIOS = ['id', 'tareaId', 'autor', 'fecha', 'texto'];
var COLS_HISTORIAL = ['tareaId', 'usuario', 'fecha', 'texto'];
var MAX_COMENTARIO = 500;

// La pestaña con ese nombre; si no existe, la crea con su encabezado y todo como texto plano
// (así Sheets no convierte fechas, horas ni números).
function hojaPlana_(nombre, columnas) {
  var ss = SpreadsheetApp.getActiveSpreadsheet(), sh = ss.getSheetByName(nombre);
  if (sh) return sh;
  sh = ss.insertSheet(nombre);
  sh.getRange(1, 1, sh.getMaxRows(), columnas.length).setNumberFormat('@');
  sh.getRange(1, 1, 1, columnas.length).setValues([columnas]).setFontWeight('bold');
  sh.setFrozenRows(1);
  return sh;
}

// Escribe filas a partir de `desde` (agregando filas a la pestaña si hace falta), siempre como texto.
function escribirFilas_(sh, desde, filas) {
  if (!filas.length) return;
  var hasta = desde + filas.length - 1;
  if (hasta > sh.getMaxRows()) sh.insertRowsAfter(sh.getMaxRows(), hasta - sh.getMaxRows());
  var r = sh.getRange(desde, 1, filas.length, filas[0].length);
  r.setNumberFormat('@');
  r.setValues(filas);
}

function agregarFilas_(sh, filas) { escribirFilas_(sh, sh.getLastRow() + 1, filas); }

// Valor de una celda como texto. Quita la comilla que pone seguro_ y convierte fechas (por si alguien
// escribió a mano en la hoja).
function texto_(v) {
  if (v instanceof Date) return isoDe_(v);
  var s = String(v == null ? '' : v);
  return /^'[=+\-@]/.test(s) ? s.slice(1) : s;
}

function json_(s, defecto) {
  try { return s ? JSON.parse(s) : defecto; } catch (e) { return defecto; }
}

// Fila de PENDIENTES -> pendiente (campos internos).
function filaATarea_(f) {
  var g = function (c) { return texto_(f[COL[c]]).trim(); };
  var fecha = parseTexto_(g('fecha'));
  var ini = parseTexto_(g('inicio'));
  return {
    id: g('id'), tarea: g('tarea'), estado: g('estado'), prioridad: g('prioridad'), resp: nombres_(g('responsables')),
    locales: nombres_(g('locales')).join(', '), fecha: fecha ? isoDe_(fecha) : '', hora: horaNorm_(g('hora')),
    horaFin: horaNorm_(g('horaFin')), inicio: ini ? isoDe_(ini) : '', repite: RECS.indexOf(g('repite')) >= 0 ? g('repite') : '',
    notas: texto_(f[COL.notas]), tags: limpiarTags_(nombres_(g('etiquetas'))), c: limpiarLista_(listaDeCelda_(g('checklist'))),
    blq: limpiarBloqueo_(json_(g('bloqueo'), null)), hoja: g('hoja') || 'MATEO', creado: g('creado'), actualizado: g('actualizado')
  };
}

// Pendiente -> fila de PENDIENTES (todo texto).
function tareaAFila_(t) {
  var f = [];
  f[COL.id] = t.id; f[COL.tarea] = seguro_(t.tarea); f[COL.estado] = t.estado; f[COL.prioridad] = t.prioridad;
  f[COL.responsables] = seguro_(t.resp.join(', ')); f[COL.locales] = t.locales; f[COL.fecha] = t.fecha;
  f[COL.hora] = t.hora; f[COL.horaFin] = t.horaFin; f[COL.inicio] = t.inicio; f[COL.repite] = t.repite;
  f[COL.notas] = seguro_(t.notas); f[COL.etiquetas] = t.tags.join(', ');
  f[COL.checklist] = t.c.length ? JSON.stringify(t.c) : ''; f[COL.bloqueo] = t.blq ? JSON.stringify(t.blq) : '';
  f[COL.hoja] = t.hoja; f[COL.creado] = t.creado; f[COL.actualizado] = t.actualizado;
  return f.map(function (x) { return x == null ? '' : String(x); });
}

// Todos los pendientes (con su número de fila en `fila`). Una sola lectura.
function leerPendientes_() {
  var sh = hojaPlana_(HOJA_DATOS, COLUMNAS), n = sh.getLastRow(), out = [];
  if (n >= 2) {
    sh.getRange(2, 1, n - 1, COLUMNAS.length).getValues().forEach(function (f, i) {
      var t = filaATarea_(f);
      if (!t.tarea) return;
      t.fila = i + 2;
      out.push(t);
    });
  }
  return {sh: sh, tareas: out};
}

// Busca por id o, si no viene, por nombre (sin distinguir mayúsculas).
function buscar_(tareas, id, nombre) {
  var k = clave_(nombre || '');
  for (var i = 0; i < tareas.length; i++) {
    if (id ? tareas[i].id === id : clave_(tareas[i].tarea) === k) return tareas[i];
  }
  return null;
}

// {tareaId: [{u, t, f}]}, en orden.
function leerComentarios_() {
  var sh = hojaPlana_(HOJA_COMENTARIOS, COLS_COMENTARIOS), n = sh.getLastRow(), out = {};
  if (n < 2) return out;
  sh.getRange(2, 1, n - 1, COLS_COMENTARIOS.length).getValues().forEach(function (f) {
    var id = texto_(f[1]), t = texto_(f[4]);
    if (!id || !t) return;
    (out[id] = out[id] || []).push({u: texto_(f[2]), t: t, f: texto_(f[3])});
  });
  return out;
}

// {tareaId: [{u, x, f}]}, en orden.
function leerHistorial_() {
  var sh = hojaPlana_(HOJA_HISTORIAL, COLS_HISTORIAL), n = sh.getLastRow(), out = {};
  if (n < 2) return out;
  sh.getRange(2, 1, n - 1, COLS_HISTORIAL.length).getValues().forEach(function (f) {
    var id = texto_(f[0]);
    if (!id) return;
    (out[id] = out[id] || []).push({u: texto_(f[1]), f: texto_(f[2]), x: texto_(f[3])});
  });
  return out;
}

function anotar_(tareaId, usuario, textos, cuando) {
  if (!textos.length) return;
  agregarFilas_(hojaPlana_(HOJA_HISTORIAL, COLS_HISTORIAL), textos.map(function (x) { return [tareaId, usuario, cuando, seguro_(x)]; }));
}

// Pendiente en el formato de la API (el que lee la app).
function tareaJson_(t, comentarios) {
  return {
    id: t.id, tarea: t.tarea, estado: t.estado, responsables: t.resp, prioridad: t.prioridad, local: t.locales,
    fecha: t.fecha, hora: t.hora, horaFin: t.horaFin, notas: t.notas, hoja: t.hoja,
    checklist: t.c, etiquetas: t.tags, comentarios: comentarios || [],
    ultimoCambio: String(t.actualizado || '').slice(0, 10),
    bloqueo: t.blq ? {m: t.blq.m || '', q: t.blq.q || '', d: t.blq.d || ''} : null
  };
}

// ---------- Migración desde las pestañas por persona ----------
// Se hace sola la primera vez que llega una petición y aún no existe PENDIENTES. No borra ni cambia nada
// de lo anterior. Si una tarea estaba en varias pestañas, queda una (la primera en orden equipo, Mateo, Joss…),
// igual que la mostraba el panel.
var HOJA_EXTRA = 'PANEL_EXTRA';
var CLAVE_MIGRACION = 'panel_migracion_v1';

function asegurarDatos_() {
  var ss = SpreadsheetApp.getActiveSpreadsheet();
  if (ss.getSheetByName(HOJA_DATOS)) return null;
  return conLock_(function () {
    if (ss.getSheetByName(HOJA_DATOS)) return null;   // otra petición migró mientras esperábamos
    return migrarDatos_();
  });
}

function leerExtrasAnteriores_() {
  var out = {}, sh = SpreadsheetApp.getActiveSpreadsheet().getSheetByName(HOJA_EXTRA);
  if (!sh || sh.getLastRow() < 2) return out;
  sh.getRange(2, 1, sh.getLastRow() - 1, 5).getDisplayValues().forEach(function (f) {
    var k = clave_(f[0]);
    if (!k) return;
    var d = json_(f[4], {}) || {};
    out[k] = {
      h: horaNorm_(f[2]), c: limpiarLista_(listaDeCelda_(f[3])), hf: horaNorm_(d.hf),
      ini: /^\d{4}-\d{2}-\d{2}$/.test(String(d.ini || '')) ? String(d.ini) : '', rec: RECS.indexOf(d.rec) >= 0 ? d.rec : '',
      tags: limpiarTags_(d.tags), blq: limpiarBloqueo_(d.blq),
      com: Array.isArray(d.com) ? d.com : [], his: Array.isArray(d.his) ? d.his : []
    };
  });
  return out;
}

function migrarDatos_() {
  var ss = SpreadsheetApp.getActiveSpreadsheet(), byName = {}, ex = leerExtrasAnteriores_();
  ss.getSheets().forEach(function (sh) { byName[sh.getName().trim().toUpperCase()] = sh; });
  var vistos = {}, filas = [], coms = [], his = [], duplicadas = 0, ahora = ahoraTxt_();
  ordenPestanas_().forEach(function (n) {
    var sh = byName[n];
    if (!sh || sh.getLastRow() < 2) return;
    sh.getRange(2, 1, sh.getLastRow() - 1, 8).getDisplayValues().forEach(function (f) {
      var nombre = limpiar_(f[0], 200), k = clave_(nombre);
      if (!k) return;
      if (vistos[k]) { duplicadas++; return; }
      vistos[k] = 1;
      var e = ex[k] || {com: [], his: [], c: [], tags: []}, id = nuevoId_(), fecha = parseTexto_(f[6]);
      var historial = e.his.filter(function (h) { return h && h.x; });
      filas.push(tareaAFila_({
        id: id, tarea: nombre, estado: limpiar_(f[1], 40), prioridad: limpiar_(f[4], 40), resp: nombres_(f[2]),
        locales: nombres_(f[5]).join(', '), fecha: fecha ? isoDe_(fecha) : '', hora: e.h || '', horaFin: e.hf || '',
        inicio: e.ini || '', repite: e.rec || '', notas: limpiarNotas_(f[7]), tags: e.tags || [], c: e.c || [], blq: e.blq || null,
        hoja: n, creado: historial.length ? String(historial[0].f || '') : '',
        actualizado: historial.length ? String(historial[historial.length - 1].f || '') : ''
      }));
      e.com.forEach(function (x) {
        var t = limpiar_(x && x.t, MAX_COMENTARIO);
        if (t) coms.push([nuevoId_(), id, limpiar_(x.u, 20), limpiar_(x.f, 16), seguro_(t)]);
      });
      historial.forEach(function (x) { his.push([id, limpiar_(x.u, 20), limpiar_(x.f, 16), seguro_(limpiar_(x.x, 200))]); });
    });
  });
  var creadas = [];
  try {
    var datos = hojaPlana_(HOJA_DATOS, COLUMNAS); creadas.push(datos);
    var hc = hojaPlana_(HOJA_COMENTARIOS, COLS_COMENTARIOS); creadas.push(hc);
    var hh = hojaPlana_(HOJA_HISTORIAL, COLS_HISTORIAL); creadas.push(hh);
    escribirFilas_(datos, 2, filas);
    escribirFilas_(hc, 2, coms);
    escribirFilas_(hh, 2, his);
    SpreadsheetApp.flush();
  } catch (err) {
    // A medias no sirve: se borran las pestañas nuevas y se vuelve a intentar en la próxima petición.
    creadas.forEach(function (sh) { try { ss.deleteSheet(sh); } catch (e) { /* ya no está */ } });
    throw new Error('No pude pasar los datos al formato nuevo: ' + err.message);
  }
  var res = {fecha: ahora, pendientes: filas.length, comentarios: coms.length, historial: his.length, duplicadas: duplicadas};
  PropertiesService.getScriptProperties().setProperty(CLAVE_MIGRACION, JSON.stringify(res));
  return res;
}

// Para ejecutar a mano desde el editor si se quiere repetir la migración: borra antes PENDIENTES,
// COMENTARIOS e HISTORIAL (¡se pierde lo hecho desde la migración anterior!) y luego ejecuta esto.
function migrarDatos() {
  var r = asegurarDatos_();
  Logger.log(r ? JSON.stringify(r) : 'Ya existe la pestaña ' + HOJA_DATOS + ': no se migró nada.');
  return r;
}

// ---------- Pendientes ----------
function validarOpcion_(lista, valor, que) {
  if (lista.indexOf(valor) < 0) throw new Error(que + ' no válido: «' + valor + '».');
  return valor;
}

function responsablesDe_(lista) {
  var r = (lista || []).map(function (x) { return limpiar_(x, 40).replace(/,/g, ' '); }).filter(Boolean).slice(0, 6);
  if (!r.length) throw new Error('Indica al menos un responsable.');
  return r;
}

/**
 * Agrega un pendiente.
 * p = {tarea, estado, prioridad, responsables: [..], locales: [..], fecha: 'yyyy-mm-dd', notas,
 *      hora, horaFin, inicio, repite, etiquetas: [..], bloqueo: {m, q, d}, checklist, actor}
 */
function agregarPendiente(p) {
  p = p || {};
  var l = listas_();
  var tarea = limpiar_(p.tarea, 200);
  if (!tarea) throw new Error('Escribe el nombre de la tarea.');
  var estado = validarOpcion_(l.estados, p.estado || 'No iniciada', 'Estado');
  var prioridad = validarOpcion_(l.prioridades, p.prioridad || (l.prioridades.indexOf('Medio') >= 0 ? 'Medio' : l.prioridades[0]), 'Prioridad');
  var resp = responsablesDe_(p.responsables);
  var hora = horaValida_(p.hora), horaFin = horaValida_(p.horaFin);
  if (horaFin && !hora) throw new Error('La hora de fin necesita una hora de inicio.');
  if (hora && horaFin && horaFin <= hora) throw new Error('La hora de fin debe ser posterior a la de inicio.');
  var fecha = isoValido_(p.fecha), inicio = isoValido_(p.inicio);
  if (p.repite && RECS.indexOf(p.repite) < 0) throw new Error('Repetición no válida.');
  if (p.repite && !fecha) throw new Error('Para repetir una tarea necesita fecha de entrega.');
  if (inicio && fecha && inicio > fecha) throw new Error('El inicio no puede ser posterior a la entrega.');
  var actor = limpiar_(p.actor, 20);

  return conLock_(function () {
    var datos = leerPendientes_();
    var otra = buscar_(datos.tareas, null, tarea);
    if (otra) throw new Error('Ya existe una tarea con ese nombre (' + otra.tarea + ').');
    var ahora = ahoraTxt_();
    var t = {
      id: nuevoId_(), tarea: tarea, estado: estado, prioridad: prioridad, resp: resp,
      locales: (p.locales || []).filter(function (x) { return l.locales.indexOf(x) >= 0; }).join(', '),
      fecha: fecha, hora: hora, horaFin: horaFin, inicio: inicio, repite: p.repite || '', notas: limpiarNotas_(p.notas),
      tags: limpiarTags_(p.etiquetas), c: limpiarLista_(p.checklist),
      blq: estado === 'Bloqueada' ? limpiarBloqueo_(p.bloqueo) : null, hoja: p.hoja || hojaPara_(resp), creado: ahora, actualizado: ahora
    };
    agregarFilas_(datos.sh, [tareaAFila_(t)]);
    anotar_(t.id, actor, ['Creó el pendiente'], ahora);
    return {hoja: t.hoja, id: t.id, pendiente: tareaJson_(t, [])};
  });
}

/**
 * Cambia campos de un pendiente que ya existe.
 * p = {id? | original, actor, cambios: {tarea?, estado?, prioridad?, responsables?: [..], locales?: [..],
 *      fecha?: 'yyyy-mm-dd' o '', notas?, hora?, horaFin?, inicio?, repite?, etiquetas?, bloqueo?, checklist?}}
 * Solo se cambian los campos que vienen en "cambios". Si la tarea se repite y se marca Completada, en vez de
 * quedar cerrada se reprograma a su próxima fecha (y el checklist se reinicia).
 */
function actualizarPendiente(p) {
  p = p || {};
  var c = {};
  Object.keys(p.cambios || {}).forEach(function (k) { c[k] = p.cambios[k]; });
  var id = limpiar_(p.id, 40), original = limpiar_(p.original, 200), actor = limpiar_(p.actor, 20);
  if (!id && !original) throw new Error('Falta la tarea que se quiere modificar.');
  if (!Object.keys(c).length) throw new Error('No hay cambios que guardar.');
  var l = listas_();

  var nuevoNombre = null;
  if ('tarea' in c) {
    nuevoNombre = limpiar_(c.tarea, 200);
    if (!nuevoNombre) throw new Error('El nombre de la tarea no puede quedar vacío.');
  }
  var resp = 'responsables' in c ? responsablesDe_(c.responsables) : null;
  if ('estado' in c) validarOpcion_(l.estados, c.estado, 'Estado');
  if ('prioridad' in c) validarOpcion_(l.prioridades, c.prioridad, 'Prioridad');
  var fechaNueva = 'fecha' in c ? isoValido_(c.fecha) : null;
  var horaNueva = 'hora' in c ? horaValida_(c.hora) : null;
  var horaFinNueva = 'horaFin' in c ? horaValida_(c.horaFin) : null;
  var inicioNuevo = 'inicio' in c ? isoValido_(c.inicio) : null;
  if ('repite' in c && c.repite && RECS.indexOf(c.repite) < 0) throw new Error('Repetición no válida.');

  return conLock_(function () {
    var datos = leerPendientes_();
    var t = buscar_(datos.tareas, id, original);
    if (!t) throw new Error('No encontré esa tarea; puede que alguien la haya cambiado. Actualiza el panel.');
    if (nuevoNombre !== null && clave_(nuevoNombre) !== clave_(t.tarea)) {
      var otra = buscar_(datos.tareas, null, nuevoNombre);
      if (otra && otra.id !== t.id) throw new Error('Ya existe una tarea con ese nombre (' + otra.tarea + ').');
    }
    var antes = JSON.parse(JSON.stringify(t)), anota = [], reprogramada = '';

    if (nuevoNombre !== null) t.tarea = nuevoNombre;
    if ('estado' in c) t.estado = c.estado;
    if ('prioridad' in c) t.prioridad = c.prioridad;
    if (resp) { t.resp = resp; t.hoja = hojaPara_(resp); }
    if ('locales' in c) t.locales = (c.locales || []).filter(function (x) { return l.locales.indexOf(x) >= 0; }).join(', ');
    if (fechaNueva !== null) t.fecha = fechaNueva;
    if ('notas' in c) t.notas = limpiarNotas_(c.notas);
    if (horaNueva !== null) t.hora = horaNueva;
    if (horaFinNueva !== null) t.horaFin = horaFinNueva;
    if (inicioNuevo !== null) t.inicio = inicioNuevo;
    if ('repite' in c) t.repite = c.repite || '';
    if ('etiquetas' in c) t.tags = limpiarTags_(c.etiquetas);
    if ('checklist' in c) t.c = limpiarLista_(c.checklist);
    if ('bloqueo' in c) t.blq = limpiarBloqueo_(c.bloqueo);   // null = quitar

    // Tarea repetitiva marcada como completada: se reprograma en vez de cerrarse.
    if (t.estado === 'Completada' && antes.estado !== 'Completada' && t.repite) {
      var base = parseTexto_(t.fecha) || new Date();
      var hoy = hoyLocal_();
      var prox = proximaFecha_(new Date(base.getFullYear(), base.getMonth(), base.getDate()), t.repite, hoy);
      if (t.inicio && antes.fecha) {
        var delta = Math.round((prox - parseTexto_(antes.fecha)) / 86400000);
        t.inicio = isoDe_(sumarDias_(parseTexto_(t.inicio), delta));
      }
      t.estado = 'No iniciada';
      t.fecha = isoDe_(prox);
      t.c = t.c.map(function (x) { var o = {t: x.t, ok: false}; if (x.f) o.f = x.f; return o; });
      reprogramada = t.fecha;
      anota.push('Completó la tarea; se reprogramó para el ' + fmtFecha_(t.fecha));
    }
    if (t.estado !== 'Bloqueada') t.blq = null;   // el bloqueo solo vale mientras está bloqueada

    if (!reprogramada && t.estado !== antes.estado) anota.push('Estado: ' + (antes.estado || 'sin estado') + ' → ' + t.estado);
    if (t.prioridad !== antes.prioridad) anota.push('Prioridad: ' + (antes.prioridad || '—') + ' → ' + t.prioridad);
    if (t.resp.join(', ') !== antes.resp.join(', ')) anota.push('Responsables: ' + (antes.resp.join(', ') || '—') + ' → ' + t.resp.join(', '));
    if (!reprogramada && t.fecha !== antes.fecha) anota.push('Fecha: ' + fmtFecha_(antes.fecha) + ' → ' + fmtFecha_(t.fecha));
    if (t.hora !== antes.hora) anota.push('Hora: ' + (antes.hora || 'sin hora') + ' → ' + (t.hora || 'sin hora'));
    if (t.tarea !== antes.tarea) anota.push('Renombró la tarea (antes: «' + antes.tarea + '»)');
    if (t.blq && JSON.stringify(t.blq) !== JSON.stringify(antes.blq)) {
      anota.push('Bloqueada: ' + t.blq.m + (t.blq.q ? ' (desbloquea: ' + t.blq.q + ')' : '') + (t.blq.d ? ' (espera: ' + t.blq.d + ')' : ''));
    }
    if (t.repite !== antes.repite) anota.push(t.repite ? 'Se repite: ' + t.repite : 'Dejó de repetirse');

    var ahora = ahoraTxt_();
    t.actualizado = ahora;
    escribirFilas_(datos.sh, t.fila, [tareaAFila_(t)]);
    anotar_(t.id, actor, anota, ahora);
    var res = {hojas: [t.hoja], avisos: [], pendiente: tareaJson_(t, leerComentarios_()[t.id])};
    if (reprogramada) res.reprogramada = reprogramada;
    return res;
  });
}

/**
 * Varios cambios en una sola petición. p = {actor, lista: [{original | id, cambios}]} (máximo 50).
 * Cada uno se aplica por separado: si uno falla, los demás siguen. Devuelve {resultados: [{ok, pendiente?, error?}]}.
 */
function actualizarVarios(p) {
  p = p || {};
  var lista = Array.isArray(p.lista) ? p.lista.slice(0, 50) : [];
  if (!lista.length) throw new Error('No hay cambios que guardar.');
  return {
    resultados: lista.map(function (x) {
      try {
        var r = actualizarPendiente({id: x && x.id, original: x && x.original, cambios: x && x.cambios, actor: p.actor});
        return {ok: true, pendiente: r.pendiente};
      } catch (err) {
        return {ok: false, error: String(err && err.message ? err.message : err)};
      }
    })
  };
}

// ---------- Comentarios ----------
function agregarComentario(p) {
  p = p || {};
  var id = limpiar_(p.id, 40), tarea = limpiar_(p.tarea, 200);
  var texto = String(p.texto == null ? '' : p.texto).replace(/\s+/g, ' ').trim().slice(0, MAX_COMENTARIO);
  if (!id && !tarea) throw new Error('Falta la tarea.');
  if (!texto) throw new Error('Escribe el comentario.');
  return conLock_(function () {
    var t = buscar_(leerPendientes_().tareas, id, tarea);
    if (!t) throw new Error('No encontré esa tarea. Actualiza el panel.');
    var item = {u: limpiar_(p.autor, 20), t: texto, f: ahoraTxt_()};
    agregarFilas_(hojaPlana_(HOJA_COMENTARIOS, COLS_COMENTARIOS), [[nuevoId_(), t.id, item.u, item.f, seguro_(texto)]]);
    try { avisarMenciones_(t.tarea, texto, item.u); } catch (e) { /* un fallo de correo no debe perder el comentario */ }
    item.pendiente = tareaJson_(t, leerComentarios_()[t.id]);
    return item;
  });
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

// ---------- Ajustes y resumen semanal por correo ----------
var CLAVE_AJUSTES = 'panel_ajustes_v1';
// dia: 0 = domingo … 6 = sábado (como Date.getDay()).
var DIAS_SEMANA = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];

function horaDe_(v, defecto) {
  var h = parseInt(v, 10);
  return h >= 0 && h <= 23 ? h : defecto;
}

function leerAjustes_() {
  var a = leerJson_(CLAVE_AJUSTES, {});
  var d = parseInt(a.dia, 10);
  var o = {correos: {}, semanal: !!a.semanal, dia: d >= 0 && d <= 6 ? d : 1, horaSemanal: horaDe_(a.horaSemanal, horaDe_(a.hora, 7))};
  personal_().forEach(function (n) { o.correos[n] = String((a.correos && a.correos[n]) || ''); });
  return o;
}

// Incluye los nombres del panel web anterior para borrar sus disparadores al guardar.
function triggersPanel_() {
  var nombres = ['panelRecordatorioDiario', 'panelRecordatorioHora', 'panelResumenSemanal'];
  return ScriptApp.getProjectTriggers().filter(function (t) { return nombres.indexOf(t.getHandlerFunction()) >= 0; });
}

/**
 * Guarda los ajustes del resumen semanal y (re)crea su disparador.
 * a = {correos: {<nombre>: correo}, semanal, dia (0 = domingo … 6 = sábado), horaSemanal}
 */
function guardarAjustes(a) {
  a = a || {};
  var d = parseInt(a.dia, 10);
  var o = {correos: {}, semanal: !!a.semanal, dia: d >= 0 && d <= 6 ? d : 1, horaSemanal: horaDe_(a.horaSemanal, 7)};
  personal_().forEach(function (n) {
    var v = String((a.correos && a.correos[n]) || '').trim();
    if (v && !/^[^\s@,;]+@[^\s@,;]+\.[^\s@,;]+$/.test(v)) throw new Error('El correo de ' + n + ' no es válido.');
    o.correos[n] = v;
  });
  if (o.semanal && !Object.keys(o.correos).some(function (n) { return o.correos[n]; })) {
    throw new Error('Escribe al menos un correo para activar el resumen.');
  }
  PropertiesService.getScriptProperties().setProperty(CLAVE_AJUSTES, JSON.stringify(o));
  triggersPanel_().forEach(function (t) { ScriptApp.deleteTrigger(t); });
  if (o.semanal) ScriptApp.newTrigger('panelResumenSemanal').timeBased().onWeekDay(ScriptApp.WeekDay[DIAS_SEMANA[o.dia]]).atHour(o.horaSemanal).create();
  return o;
}

function abierta_(t) { return !!t.estado && t.estado.toLowerCase() !== 'completada'; }

// ¿La tarea es de esa persona? Si hay varias del personal, cuenta para todas; si no hay ninguna, por grupo.
function involucra_(t, quien) {
  var ps = personasDe_(t.resp);
  if (ps.length) return ps.indexOf(quien) >= 0;
  if (t.hoja === HOJA_EQUIPO) return true;
  return t.hoja === tabDe_(quien);
}

function hoyLocal_() { var d = new Date(); return new Date(d.getFullYear(), d.getMonth(), d.getDate()); }

function fmtCorta_(d) { return d.getDate() + '/' + (d.getMonth() + 1); }

function esc_(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return {'&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;'}[c]; }); }

function lineaTarea_(t) {
  var q = [], f = parseTexto_(t.fecha);
  if (f) q.push(fmtCorta_(f));
  if (t.hora) q.push(t.hora + (t.horaFin ? '–' + t.horaFin : ''));
  if (t.prioridad) q.push(t.prioridad);
  if (t.locales) q.push(t.locales);
  return '<li style="margin:4px 0"><b>' + esc_(t.tarea) + '</b>' + (q.length ? ' <span style="color:#6B7280">· ' + esc_(q.join(' · ')) + '</span>' : '') + '</li>';
}

function bloque_(titulo, lista, color) {
  if (!lista.length) return '';
  return '<h3 style="margin:18px 0 6px;font-size:14px;color:' + color + '">' + esc_(titulo) + ' (' + lista.length + ')</h3><ul style="margin:0;padding-left:18px">' + lista.map(lineaTarea_).join('') + '</ul>';
}

var URL_APP = 'https://panel-pendientes-rust.vercel.app';

function marco_(titulo, cuerpo) {
  return '<div style="font-family:Arial,Helvetica,sans-serif;max-width:560px;margin:0 auto;color:#111827">' +
    '<h2 style="font-size:18px;margin:0 0 4px">' + esc_(titulo) + '</h2>' + cuerpo +
    '<p style="margin-top:22px"><a href="' + esc_(URL_APP) + '" style="background:#111827;color:#fff;padding:9px 16px;border-radius:8px;text-decoration:none;font-size:13px">Abrir el panel</a></p>' +
    '<p style="color:#9CA3AF;font-size:11px;margin-top:18px">Aviso automático del Panel de Pendientes.</p></div>';
}

function enviar_(para, asunto, html) {
  MailApp.sendEmail({to: para, subject: asunto, htmlBody: html, name: 'Panel de Pendientes'});
}

// Disparador semanal (el día elegido en Ajustes): qué se completó, qué está atrasado y qué viene.
function panelResumenSemanal() {
  asegurarDatos_();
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
  var hoy = hoyLocal_(), prox = sumarDias_(hoy, 7), env = 0;
  var tareas = leerPendientes_().tareas, his = leerHistorial_();
  var desde = Utilities.formatDate(sumarDias_(hoy, -7), Session.getScriptTimeZone(), "yyyy-MM-dd'T'00:00");
  var fechaDe = function (t) { return parseTexto_(t.fecha); };
  personal_().forEach(function (q) {
    var to = a.correos[q];
    if (!to) return;
    var mias = tareas.filter(function (t) { return involucra_(t, q); });
    var abiertas = mias.filter(abierta_);
    var venc = abiertas.filter(function (t) { return fechaDe(t) && fechaDe(t) < hoy; });
    var vienen = abiertas.filter(function (t) { return fechaDe(t) && fechaDe(t) >= hoy && fechaDe(t) < prox; })
      .sort(function (x, y) { return fechaDe(x) - fechaDe(y); });
    var hechas = mias.filter(function (t) {
      return (his[t.id] || []).some(function (h) { return String(h.f || '') >= desde && /→ Completada|Completó/.test(String(h.x || '')); });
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

// ---------- API JSON para la app ----------
// 1) Ejecuta UNA VEZ crearTokenApi() desde el editor y copia el token del registro (Ver > Registros).
// 2) Implementar > Nueva versión. El enlace /exec recibe POST con JSON:
//    {"token":"...","accion":"leer" | "agregar" | "actualizar" | "actualizarVarios" | "comentar" | "agregarPersona" |
//     "quitarPersona" | "guardarListas" | "guardarOpciones" | "leerAjustes" | "guardarAjustes" | "enviarResumenSemanal", "datos":{...}}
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
  var coms = leerComentarios_();
  var tareas = leerPendientes_().tareas.map(function (t) { return tareaJson_(t, coms[t.id]); });
  return {tareas: tareas, config: PESTANAS, listas: listas_(), protegidas: ESTADOS_PROTEGIDOS, opcionesExtra: opcionesExtra_(),
    personal: personal_(), hora: ahoraTxt_()};
}

function doPost(e) {
  try {
    var cuerpo = JSON.parse((e && e.postData && e.postData.contents) || '{}');
    if (!tokenOk_(cuerpo.token)) return respuestaJson_({ok: false, error: 'No autorizado.'});
    var d = cuerpo.datos || {};
    asegurarDatos_();
    var r;
    switch (cuerpo.accion) {
      case 'leer': r = apiLeer_(); break;
      case 'agregar': r = agregarPendiente(d); break;
      case 'actualizar': r = actualizarPendiente(d); break;
      case 'actualizarVarios': r = actualizarVarios(d); break;
      case 'comentar': r = agregarComentario(d); break;
      case 'agregarPersona': r = agregarPersona(d); break;
      case 'quitarPersona': r = quitarPersona(d.nombre); break;
      case 'guardarOpciones': r = guardarOpciones(d); break;
      case 'guardarListas': r = guardarListas(d); break;
      case 'leerAjustes': r = {ajustes: leerAjustes_(), personal: personal_()}; break;
      case 'guardarAjustes': r = {ajustes: guardarAjustes(d), personal: personal_()}; break;
      case 'enviarResumenSemanal': r = enviarResumenSemanal(); break;
      default: throw new Error('Acción no válida.');
    }
    return respuestaJson_({ok: true, resultado: r});
  } catch (err) {
    return respuestaJson_({ok: false, error: String(err && err.message ? err.message : err)});
  }
}
