/// Prioridad que se dijo en la frase.
enum PrioridadDictado { ninguna, alta, media, baja }

/// Lo que se entendió de una frase dictada, p. ej.
/// «Llamar al DJ mañana a las 5 de la tarde para Joss».
class ResultadoDictado {
  const ResultadoDictado({
    required this.tarea,
    this.fecha,
    this.hora = '',
    this.personas = const [],
    this.prioridad = PrioridadDictado.ninguna,
    this.locales = const [],
  });

  final String tarea;
  final DateTime? fecha;

  /// "HH:mm" o vacío.
  final String hora;

  /// Nombres del personal mencionados con «para …», «con …», «asignado a …» (o «para mí»).
  final List<String> personas;

  /// «urgente», «cuanto antes» → alta; «prioridad media» → media; «no es urgente», «sin prisa» → baja.
  final PrioridadDictado prioridad;

  /// Locales mencionados («en Aqua», «en el local IDV»), con el nombre tal como están en el panel.
  final List<String> locales;

  bool get urgente => prioridad == PrioridadDictado.alta;
}

const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _dias = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];

/// Números dichos con palabras (hasta 59, los que se usan para horas, minutos y días).
final Map<String, int> _numeros = () {
  const unidades = ['', 'uno', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve'];
  const sueltos = {
    'un': 1, 'una': 1, 'uno': 1, 'primero': 1, 'dos': 2, 'tres': 3, 'cuatro': 4, 'cinco': 5, 'seis': 6, //
    'siete': 7, 'ocho': 8, 'nueve': 9, 'diez': 10, 'once': 11, 'doce': 12, 'trece': 13, 'catorce': 14,
    'quince': 15, 'dieciseis': 16, 'diecisiete': 17, 'dieciocho': 18, 'diecinueve': 19, 'veinte': 20,
    'veintiuno': 21, 'veintiun': 21, 'veintidos': 22, 'veintitres': 23, 'veinticuatro': 24, 'veinticinco': 25,
    'veintiseis': 26, 'veintisiete': 27, 'veintiocho': 28, 'veintinueve': 29, 'treinta': 30, 'cuarenta': 40,
    'cincuenta': 50,
  };
  final r = Map<String, int>.of(sueltos);
  for (final (nombre, base) in [('treinta', 30), ('cuarenta', 40), ('cincuenta', 50)]) {
    for (var i = 1; i < 10; i++) {
      r['$nombre y ${unidades[i]}'] = base + i;
    }
  }
  return r;
}();

/// Alternativa de regex con los números en palabras (los más largos primero) o en cifras.
final _palabrasNum = (_numeros.keys.toList()..sort((a, b) => b.length - a.length)).join('|');
final _num = '(\\d{1,2}|$_palabrasNum)';

/// Igual que [_num] pero sin capturar (para usarlo dentro de otros grupos).
final _numNc = '(?:\\d{1,2}|$_palabrasNum)';

String _sinAcentos(String s) {
  const de = 'áéíóúüñàèìòù';
  const a = 'aeiouunaeiou';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = de.indexOf(ch);
    b.write(i < 0 ? ch : a[i]);
  }
  return b.toString();
}

int? _numero(String? s) => s == null ? null : int.tryParse(s) ?? _numeros[s];

/// Clave fonética para comparar nombres como los escribe el dictado: «Joss», «Jos» y «Yos» dan lo mismo,
/// igual que «Vanessa» y «Banesa».
String clavePronunciacion(String s) {
  var t = _sinAcentos(s.toLowerCase()).replaceAll(RegExp('[^a-z ]'), '');
  t = t
      .replaceAll('ch', '#')
      .replaceAll('h', '')
      .replaceAll('ll', 'y')
      .replaceAll('j', 'y')
      .replaceAll('v', 'b')
      .replaceAll('w', 'u')
      .replaceAll('z', 's')
      .replaceAll(RegExp('c(?=[ei])'), 's')
      .replaceAll(RegExp('qu(?=[ao])'), 'ku') // «Aqua» suena «akua»
      .replaceAll('qu', 'k')
      .replaceAll('c', 'k')
      .replaceAll('x', 'ks')
      .replaceAll(RegExp(r'(?<=[a-z])i(?=[aeou]|$)'), 'y') // «Dany» ~ «Dani»
      .replaceAll(RegExp(r'y$'), 'i')
      .replaceAll('#', 'ch');
  return t.replaceAllMapped(RegExp(r'([a-z])\1+'), (m) => m.group(1)!);
}

int _distancia(String a, String b) {
  var previa = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final fila = [i, ...List<int>.filled(b.length, 0)];
    for (var j = 1; j <= b.length; j++) {
      final costo = a[i - 1] == b[j - 1] ? 0 : 1;
      fila[j] = [previa[j] + 1, fila[j - 1] + 1, previa[j - 1] + costo].reduce((x, y) => x < y ? x : y);
    }
    previa = fila;
  }
  return previa[b.length];
}

/// Si una palabra dictada es ese nombre: igual al pronunciarse, o con una letra de diferencia si es largo.
bool _pareceNombre(String dicho, String nombre, {int largoMinimo = 5}) {
  final a = clavePronunciacion(dicho), b = clavePronunciacion(nombre);
  if (a.isEmpty || b.isEmpty) return false;
  if (a == b) return true;
  return a.length >= largoMinimo && b.length >= largoMinimo && _distancia(a, b) <= 1;
}

/// Texto con las partes ya entendidas tapadas con espacios. [norm] es la misma frase en minúsculas
/// y sin acentos (misma longitud), para buscar sin preocuparse por mayúsculas ni tildes.
class _Frase {
  _Frase(String texto)
      : original = texto,
        norm = _sinAcentos(texto.toLowerCase());

  String original;
  String norm;

  /// Busca [patron] y, si aparece, lo tapa y devuelve la coincidencia.
  RegExpMatch? tomar(String patron) {
    final m = RegExp(patron).firstMatch(norm);
    if (m != null) tapar(m.start, m.end);
    return m;
  }

  void tapar(int desde, int hasta) {
    final relleno = ' ' * (hasta - desde);
    original = original.replaceRange(desde, hasta, relleno);
    norm = norm.replaceRange(desde, hasta, relleno);
  }
}

const _b = r'(?<![a-z0-9])'; // inicio de palabra
const _e = r'(?![a-z0-9])'; // fin de palabra

const _periodos = 'de la manana|de la tarde|de la noche|de la madrugada|en la manana|en la tarde|en la noche|'
    'en la madrugada|por la manana|por la tarde|por la noche|del dia|de medio dia|de mediodia|'
    r'am|pm|a\.\s?m\.?|p\.\s?m\.?|hrs|horas|h';

/// Interpreta una frase dictada en español: separa la tarea de la fecha, la hora, para quién es, el local
/// y la prioridad. [personas] son los nombres del personal que se pueden reconocer, [yo] quien dicta
/// («para mí») y [locales] los locales del panel.
ResultadoDictado interpretarDictado(
  String texto,
  DateTime ahora, {
  List<String> personas = const [],
  String? yo,
  List<String> locales = const [],
}) {
  // El dictado de Android separa «p. m.» con espacios especiales: se pasan a espacios normales.
  final f = _Frase(' ${texto.trim().replaceAll(RegExp('[   ]'), ' ')} ');
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);

  _quitarOrdenes(f);
  final prioridad = _prioridad(f);

  var (fecha, hora) = _horaRelativa(f, ahora);
  if (hora.isEmpty) hora = _hora(f);
  // «por la tarde» sin hora: no es una fecha (evita confundir «mañana» de «por la mañana»).
  f.tomar('$_b(por|en|de|a) la (manana|tarde|noche|madrugada)$_e');
  fecha ??= _fecha(f, hoy);

  // Hora sin fecha: hoy, o mañana si esa hora ya pasó.
  if (fecha == null && hora.isNotEmpty) {
    final partes = hora.split(':');
    final cuando = DateTime(hoy.year, hoy.month, hoy.day, int.parse(partes[0]), int.parse(partes[1]));
    fecha = cuando.isAfter(ahora) ? hoy : hoy.add(const Duration(days: 1));
  }

  final elegidas = _personas(f, personas, yo);
  final lugares = _locales(f, locales);
  _quitarOrdenes(f); // «recuérdame mañana que tengo que…»: la orden queda al principio al quitar la fecha

  return ResultadoDictado(
    tarea: _limpiar(f.original),
    fecha: fecha,
    hora: hora,
    personas: elegidas,
    prioridad: prioridad,
    locales: lugares,
  );
}

/// Órdenes y muletillas al principio («recuérdame que tengo que…», «oye, agenda…») y al final («por favor»).
void _quitarOrdenes(_Frase f) {
  const orden = r'^[\s,.;:]*(ok google|oye|hola|por favor|recuerdame|recordarme|recuerda|recuerdales?|recordar|'
      r'agendame|agenda|agendar|anota|anotar|anotame|apunta|apuntar|apuntame|'
      r'(crea|crear|creame|nuevo|nueva|agrega|agregar|agregame|anade|pon|poner|ponme|programa|programar)'
      r'( un| una)? (pendiente|tarea|recordatorio|evento|cita)( de| que)?|'
      r'que|tengo que|tenemos que|hay que|debo|debemos|no olvidar|no olvides|'
      r'no te olvides de|no me dejes olvidar|acuerdate de|acordarme de|que no se me olvide)(?![a-z0-9]):?';
  while (f.tomar(orden) != null) {}
  while (f.tomar(r'[\s,.;:]*(por favor|gracias)[\s,.;:!]*$') != null) {}
}

PrioridadDictado _prioridad(_Frase f) {
  if (f.tomar('$_b(con |de )?(prioridad baja|baja prioridad|no (es |tan )?urgente|nada urgente|sin prisa|'
          'sin apuro|cuando (se )?puedas?|cuando haya tiempo)$_e') !=
      null) {
    return PrioridadDictado.baja;
  }
  if (f.tomar('$_b(con |de )?(prioridad (media|normal)|media prioridad)$_e') != null) return PrioridadDictado.media;
  if (f.tomar('$_b(es |con |de )?(muy |super )?(urgente|urgencia|importante|prioridad alta|alta prioridad|'
          'con prioridad|lo antes posible|cuanto antes|lo mas pronto posible|asap|ya mismo)$_e') !=
      null) {
    return PrioridadDictado.alta;
  }
  return PrioridadDictado.ninguna;
}

/// «en media hora», «dentro de 2 horas», «en 15 minutos»: fecha y hora desde ahora (redondeada a 5 minutos).
(DateTime?, String) _horaRelativa(_Frase f, DateTime ahora) {
  final m = f.tomar('$_b(en|dentro de|de aqui a)\\s+(?:(media hora)|$_num\\s+(horas?|minutos?|min)'
      '(\\s+y\\s+media)?)$_e');
  if (m == null) return (null, '');
  var minutos = 30;
  if (m.group(2) == null) {
    final n = _numero(m.group(3)) ?? 0;
    minutos = m.group(4)!.startsWith('h') ? n * 60 : n;
    if (m.group(5) != null) minutos += 30;
  }
  var t = ahora.add(Duration(minutes: minutos));
  final resto = t.minute % 5;
  if (resto != 0 || t.second > 0) t = t.add(Duration(minutes: 5 - resto, seconds: -t.second));
  return (DateTime(t.year, t.month, t.day), _hhmm(t.hour, t.minute));
}

String _hhmm(int h, int m) => '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

/// Hora y minutos de una coincidencia: grupos (hora, :mm, «y …», «menos cuarto»).
(int, int)? _horaMin(String? h, String? mm, String? y, String? menos) {
  var hora = _numero(h);
  if (hora == null) return null;
  var min = int.tryParse(mm ?? '') ?? 0;
  if (y != null) {
    min = switch (y) { 'media' => 30, 'cuarto' => 15, _ => _numero(y) ?? 0 };
  }
  if (menos != null) {
    hora -= 1;
    min = 60 - (menos == 'cuarto' ? 15 : (menos == 'media' ? 30 : _numero(menos) ?? 0));
  }
  return (hora, min);
}

/// Pasa a 24 horas según «de la tarde», «am», «de la noche»…; sin nada, de 1 a 7 es de la tarde.
int _a24(int h, String periodo) {
  final noche = periodo.contains('noche');
  final tarde = periodo.contains('tarde') || noche || periodo.startsWith('p');
  final manana =
      periodo.contains('manana') || periodo.contains('madrugada') || periodo == 'am' || periodo.startsWith('a.');
  final formato24 = periodo == 'h' || periodo == 'hrs' || periodo == 'horas';
  final mediodia = periodo.contains('dia');
  if (h == 12) return (manana || noche) ? 0 : 12; // «12 de la noche» es medianoche
  if (mediodia) return h;
  if (tarde && h < 12) return h + 12;
  if (!tarde && !manana && !formato24 && h >= 1 && h <= 7) return h + 12;
  return h;
}

String _hora(_Frase f) {
  if (f.tomar('$_b(a |al |para el |el )?(mediodia|medio dia)$_e') != null) return '12:00';
  if (f.tomar('$_b(a la |a )?medianoche$_e') != null) return '00:00';
  if (f.tomar('$_b(a |a la )?primera hora( de la manana)?$_e') != null) return '08:00';

  final minutos = '(?::(\\d{2})|\\s+y\\s+(media|cuarto|$_numNc)|\\s+menos\\s+(cuarto|$_numNc))?(?:\\s+en punto)?';
  const periodo = '(?:\\s*($_periodos))?';

  // Rango: «de 3 a 5 de la tarde», «desde las 10 hasta las 12»: se toma el inicio.
  final rango = f.tomar('$_b(?:de|desde)(?: las| la)?\\s+$_num$minutos\\s+(?:a|hasta)(?: las| la)?\\s+'
      '$_num$minutos$periodo$_e');
  if (rango != null) {
    final ini = _horaMin(rango.group(1), rango.group(2), rango.group(3), rango.group(4));
    final fin = _horaMin(rango.group(5), rango.group(6), rango.group(7), rango.group(8));
    if (ini != null && fin != null) {
      final p = rango.group(9) ?? '';
      final fin24 = _a24(fin.$1, p);
      var h = _a24(ini.$1, p);
      // «de 11 a 1 de la tarde»: el inicio es antes del fin.
      if (h > fin24 && ini.$1 < 12) h = ini.$1;
      return _valida24(h, ini.$2);
    }
  }

  // «a las 5 y media de la tarde», «a las 17:30», «a la una», «tipo 8».
  final larga = f.tomar('$_b(?:a eso de las|como a las|a las|a la|sobre las|tipo|para las|desde las)\\s+'
      '$_num$minutos$periodo$_e');
  if (larga != null) {
    final hm = _horaMin(larga.group(1), larga.group(2), larga.group(3), larga.group(4));
    if (hm != null) return _valida24(_a24(hm.$1, larga.group(5) ?? ''), hm.$2);
  }
  // «17:30», «5:30 pm».
  final corta = f.tomar('$_b(\\d{1,2}):(\\d{2})(?:\\s*($_periodos))?$_e');
  if (corta != null) {
    return _valida24(_a24(int.parse(corta.group(1)!), corta.group(3) ?? ''), int.parse(corta.group(2)!));
  }
  // «8 de la noche», «5 pm» sin «a las»: solo con el período, para no confundir con otros números.
  final suelta = f.tomar('$_b$_num(?:\\s+y\\s+(media|cuarto))?\\s*(de la manana|de la tarde|de la noche|'
      'de la madrugada|am|pm|a\\.\\s?m\\.?|p\\.\\s?m\\.?)$_e');
  if (suelta != null) {
    final hm = _horaMin(suelta.group(1), null, suelta.group(2), null);
    if (hm != null) return _valida24(_a24(hm.$1, suelta.group(3)!), hm.$2);
  }
  return '';
}

String _valida24(int h, int m) => (h >= 0 && h < 24 && m >= 0 && m < 60) ? _hhmm(h, m) : '';

DateTime? _fecha(_Frase f, DateTime hoy) {
  final mesAlt = '${_meses.join('|')}|setiembre';
  final diaSemana = _dias.join('|');
  const proxSemana = '(?:la semana que viene|la proxima semana|la semana proxima|la otra semana|la siguiente semana)';
  RegExpMatch? m;

  // «el lunes 7 de diciembre», «el 3 de diciembre del 2027», «el primero de enero».
  if ((m = f.tomar('$_b(?:para |hasta |del |de )?(?:el |este |esta )?(?:(?:$diaSemana) )?(?:dia )?$_num de '
          '($mesAlt)(?: de(?:l)? (\\d{4}))?$_e')) !=
      null) {
    final mes = m!.group(2) == 'setiembre' ? 9 : _meses.indexOf(m.group(2)!) + 1;
    final d = _numero(m.group(1));
    return d == null ? null : _armar(hoy, d, mes, m.group(3));
  }
  // «25/12», «25/12/2026», «25-12».
  if ((m = f.tomar('$_b(?:para |hasta |del |de )?(?:el )?(\\d{1,2})[/-](\\d{1,2})(?:[/-](\\d{2,4}))?$_e')) != null) {
    return _armar(hoy, int.parse(m!.group(1)!), int.parse(m.group(2)!), m.group(3));
  }
  if (f.tomar('$_b(para )?pasado manana$_e') != null) return hoy.add(const Duration(days: 2));
  // «esta tarde», «esta noche», «hoy mismo».
  if (f.tomar('$_b(para )?(hoy( mismo)?|esta (manana|tarde|noche))$_e') != null) return hoy;
  if (f.tomar('$_b(para |hasta )?manana$_e') != null) return hoy.add(const Duration(days: 1));
  // «el martes de la próxima semana».
  if ((m = f.tomar('$_b(?:para |hasta )?(?:el )?($diaSemana) de $proxSemana$_e')) != null) {
    final lunes = hoy.add(Duration(days: 8 - hoy.weekday));
    return lunes.add(Duration(days: _dias.indexOf(m!.group(1)!)));
  }
  // «dentro de 3 días», «en dos semanas», «en un mes».
  if ((m = f.tomar('$_b(?:dentro de|en|de aqui a) $_num (dias?|semanas?|mes(?:es)?)( mas)?$_e')) != null) {
    final n = _numero(m!.group(1)) ?? 0;
    final unidad = m.group(2)!;
    if (unidad.startsWith('mes')) return _sumarMeses(hoy, n);
    return hoy.add(Duration(days: unidad.startsWith('semana') ? n * 7 : n));
  }
  if (f.tomar('$_b(?:para |hasta )?$proxSemana$_e') != null) {
    return hoy.add(Duration(days: 8 - hoy.weekday)); // el lunes siguiente
  }
  // «el fin de semana»: el próximo sábado (o hoy si ya es fin de semana).
  if (f.tomar('$_b(?:para |hasta )?(?:el |este )?(?:proximo )?fin de semana$_e') != null) {
    return hoy.weekday >= DateTime.saturday ? hoy : hoy.add(Duration(days: DateTime.saturday - hoy.weekday));
  }
  if (f.tomar('$_b(?:para |hasta |a )?(?:fin|finales|final) de(?:l)? mes$_e') != null) {
    return DateTime(hoy.year, hoy.month + 1, 0);
  }
  // «el 5 del mes que viene».
  if ((m = f.tomar('$_b(?:para |hasta )?(?:el )?(?:dia )?$_num del? (?:mes que viene|proximo mes|siguiente mes)$_e')) !=
      null) {
    final d = _numero(m!.group(1));
    return d == null ? null : _valida(hoy.year, hoy.month + 1, d, normalizar: true);
  }
  if (f.tomar('$_b(?:para |hasta )?(?:el )?(?:mes que viene|proximo mes|siguiente mes)$_e') != null) {
    return DateTime(hoy.year, hoy.month + 1, 1);
  }
  // «el viernes», «este jueves», «el próximo lunes», «el lunes que viene», «el lunes 7».
  if ((m = f.tomar('$_b(?:para |hasta |del |de )?(?:el |este |esta )?(?:proximo |proxima )?($diaSemana)'
          '(?: que viene| proximo)?(?: $_num)?$_e')) !=
      null) {
    final objetivo = _dias.indexOf(m!.group(1)!) + 1;
    final d = _numero(m.group(2));
    if (d != null) return _diaDelMes(hoy, d);
    var dif = (objetivo - hoy.weekday) % 7;
    if (dif == 0) dif = 7; // «el miércoles» dicho un miércoles es el de la semana siguiente
    return hoy.add(Duration(days: dif));
  }
  // «el 15», «el día 3»: este mes, o el siguiente si ya pasó.
  if ((m = f.tomar('$_b(?:para |hasta )?el (?:dia )?(\\d{1,2})$_e')) != null ||
      (m = f.tomar('$_b(?:para |hasta )?el dia $_num$_e')) != null) {
    final d = _numero(m!.group(1));
    return d == null ? null : _diaDelMes(hoy, d);
  }
  return null;
}

/// El día [d] de este mes, o del siguiente si ya pasó.
DateTime? _diaDelMes(DateTime hoy, int d) {
  if (d >= hoy.day) return _valida(hoy.year, hoy.month, d);
  return _valida(hoy.year, hoy.month + 1, d, normalizar: true);
}

DateTime _sumarMeses(DateTime d, int n) {
  final ultimo = DateTime(d.year, d.month + n + 1, 0).day;
  return DateTime(d.year, d.month + n, d.day > ultimo ? ultimo : d.day);
}

DateTime? _armar(DateTime hoy, int dia, int mes, String? anioTexto) {
  if (anioTexto != null) {
    var a = int.parse(anioTexto);
    if (a < 100) a += 2000;
    return _valida(a, mes, dia);
  }
  // Sin año: la próxima vez que llegue esa fecha.
  final esteAnio = _valida(hoy.year, mes, dia);
  if (esteAnio != null && esteAnio.isBefore(hoy)) return _valida(hoy.year + 1, mes, dia);
  return esteAnio;
}

/// Fecha válida o null. Con [normalizar], un mes 13 pasa a enero del año siguiente.
DateTime? _valida(int anio, int mes, int dia, {bool normalizar = false}) {
  if (normalizar && mes > 12) {
    anio += (mes - 1) ~/ 12;
    mes = (mes - 1) % 12 + 1;
  }
  if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;
  final f = DateTime(anio, mes, dia);
  return f.month == mes ? f : null;
}

/// Personas tras «para», «con», «asignado a», «a cargo de», «responsable»: «para Joss», «para Mateo y Ana»,
/// «para mí y para Joss». Los nombres se reconocen aunque el dictado los escriba distinto («Jos», «Yos»).
List<String> _personas(_Frase f, List<String> personas, String? yo) {
  if (personas.isEmpty) return const [];
  final elegidas = <String>[];
  final palabra = RegExp(r'[a-z]+');
  final inicio = RegExp('$_b(?:para|con|asignad[oa] a|asignar(?:lo|la|le)? a|asignale a|asignalo a|a cargo de|'
      'encargad[oa]|responsables?|que lo haga|que la haga)\\s+');
  final separador = RegExp(r'\s*(?:,|\by\b|\be\b)\s*(?:(?:para|con)\s+)?|\s+(?:para|con)\s+');
  var desde = 0;
  while (true) {
    final m = inicio.firstMatch(f.norm.substring(desde));
    if (m == null) break;
    final ini = desde + m.start;
    var pos = desde + m.end, fin = -1;
    while (true) {
      String? nombre;
      var finNombre = pos;
      final p = palabra.matchAsPrefix(f.norm, pos);
      if (p != null) {
        final w = p.group(0)!;
        if (w == 'mi' && yo != null && _terminaGrupo(f.norm, p.end)) {
          nombre = yo;
          finNombre = RegExp(r'\s+mism[oa](?![a-z])').matchAsPrefix(f.norm, p.end)?.end ?? p.end;
        } else {
          // Primero igual al pronunciarse; si ninguno, el más parecido (así «Mario» no se toma por «María»).
          for (final exacto in [true, false]) {
            for (final n in personas) {
              // Nombres de varias palabras: se compara el mismo número de palabras.
              final partes = n.trim().split(RegExp(r'\s+')).length;
              final trozo = RegExp('[a-z]+(?:\\s+[a-z]+){${partes - 1}}').matchAsPrefix(f.norm, pos);
              if (trozo == null) continue;
              final ok = exacto
                  ? clavePronunciacion(trozo.group(0)!) == clavePronunciacion(n)
                  : _pareceNombre(trozo.group(0)!, n);
              if (ok) {
                nombre = n;
                finNombre = trozo.end;
                break;
              }
            }
            if (nombre != null) break;
          }
        }
      }
      if (nombre == null) break;
      if (!elegidas.contains(nombre)) elegidas.add(nombre);
      fin = finNombre;
      final s = separador.matchAsPrefix(f.norm, finNombre);
      if (s == null || s.end == finNombre) break;
      pos = s.end;
    }
    if (fin > 0) {
      f.tapar(ini, fin);
      desde = fin;
    } else {
      desde = desde + m.end;
    }
    if (desde >= f.norm.length) break;
  }
  return elegidas;
}

/// Tras «para mí» no sigue otra palabra que lo haga parte de la tarea («para mi mamá»).
bool _terminaGrupo(String norm, int pos) {
  final resto = norm.substring(pos).trimLeft();
  if (resto.isEmpty || RegExp(r'^[,.;:!?]').hasMatch(resto)) return true;
  return RegExp(r'^(y|e|para|con|que|mismo|misma)(?![a-z])').hasMatch(resto);
}

/// Locales nombrados: exactos en cualquier parte («en Aqua»); tras «local» o «salón» también si el dictado
/// los escribe parecido. Las siglas se aceptan deletreadas («i d v»).
List<String> _locales(_Frase f, List<String> locales) {
  final hallados = <String>[];
  final ordenados = [...locales]..sort((a, b) => b.length - a.length);
  const previo = r'(?:(?:en|del|de|para|al?)\s+)?(?:(?:el|la)\s+)?(?:(?:local|salon|sede)\s+)?';
  for (final l in ordenados) {
    final n = _sinAcentos(l.toLowerCase().trim());
    if (n.isEmpty) continue;
    final esSigla = RegExp(r'^[a-z]{2,4}$').hasMatch(n) && l.trim() == l.trim().toUpperCase();
    final cuerpo = esSigla
        ? n.split('').map((c) => c == 'v' || c == 'b' ? '[vb]' : RegExp.escape(c)).join(r'[\s.]*')
        : n.split(RegExp(r'\s+')).map(RegExp.escape).join(r'\s+');
    if (f.tomar('$_b$previo$cuerpo$_e') != null) hallados.add(l);
  }
  // «en agua», «en el local Akua»: tras «en», «del» o «local», un nombre que suena parecido.
  final tras = RegExp('$_b(?:(?:en|del|al)\\s+(?:(?:el|la)\\s+)?(?:(?:local|salon|sede)\\s+)?|'
      '(?:local|salon|sede)\\s+)([a-z]+)$_e');
  for (final m in tras.allMatches(f.norm).toList()) {
    for (final l in ordenados) {
      if (!hallados.contains(l) && !l.contains(' ') && _pareceNombre(m.group(1)!, l, largoMinimo: 4)) {
        hallados.add(l);
        f.tapar(m.start, m.end);
        break;
      }
    }
  }
  return hallados;
}

/// Quita espacios sobrantes y conectores que quedaron sueltos en los extremos, y pone mayúscula inicial.
String _limpiar(String s) {
  var t = s.replaceAll(RegExp(r'\s+'), ' ').replaceAllMapped(RegExp(r'\s+([,.;:])'), (m) => m.group(1)!).trim();
  final sueltos = RegExp(
      r'^[,.;:]+|^(?:y|e|el|la|los|las|un|una|de|del|a|al|para|que|en|con|es)\s+|'
      r'\s+(?:y|e|el|la|los|las|de|del|a|al|para|que|en|con|es|desde|hasta)$|[\s,.;:]+$',
      caseSensitive: false);
  String antes;
  do {
    antes = t;
    t = t.replaceAll(sueltos, '').trim();
    // Comas que quedaron dobles al quitar algo del medio.
    t = t.replaceAll(RegExp(r',(\s*,)+'), ',');
  } while (t != antes);
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1);
}
