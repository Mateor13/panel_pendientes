/// Lo que se entendió de una frase dictada, p. ej.
/// «Llamar al DJ mañana a las 5 de la tarde para Joss».
class ResultadoDictado {
  const ResultadoDictado({
    required this.tarea,
    this.fecha,
    this.hora = '',
    this.personas = const [],
    this.urgente = false,
  });

  final String tarea;
  final DateTime? fecha;

  /// "HH:mm" o vacío.
  final String hora;

  /// Nombres del personal mencionados con «para …».
  final List<String> personas;

  /// Se dijo «urgente», «importante» o «prioridad alta».
  final bool urgente;
}

const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio', //
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _dias = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];
const _numeros = {
  'un': 1, 'una': 1, 'uno': 1, 'dos': 2, 'tres': 3, 'cuatro': 4, 'cinco': 5, 'seis': 6, //
  'siete': 7, 'ocho': 8, 'nueve': 9, 'diez': 10, 'once': 11, 'doce': 12,
};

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

int? _numero(String s) => int.tryParse(s) ?? _numeros[s];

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
    if (m == null) return null;
    final relleno = ' ' * (m.end - m.start);
    original = original.replaceRange(m.start, m.end, relleno);
    norm = norm.replaceRange(m.start, m.end, relleno);
    return m;
  }
}

const _b = r'(?<![a-z0-9])'; // inicio de palabra
const _e = r'(?![a-z0-9])'; // fin de palabra
final _horaNum = '(\\d{1,2}|${_numeros.keys.join('|')})';

/// Interpreta una frase dictada en español: separa la tarea de la fecha, la hora, para quién es
/// y si es urgente. [personas] son los nombres del personal que se pueden reconocer tras «para».
ResultadoDictado interpretarDictado(String texto, DateTime ahora, {List<String> personas = const []}) {
  final f = _Frase(' ${texto.trim()} ');
  final hoy = DateTime(ahora.year, ahora.month, ahora.day);

  // Órdenes al principio: «recuérdame», «agenda», «crea una tarea para»…
  f.tomar('^\\s*(recuerdame|recordarme|recuerda|agendame|agenda|agendar|anota|anotar|apunta|apuntar|'
      '(crea|crear|nuevo|nueva|agrega|agregar|pon|poner)( un| una)?( pendiente| tarea| recordatorio)?( de| que)?|'
      'tengo que|hay que)$_e:?');

  // Urgencia.
  final urgente = f.tomar('$_b(es )?(muy )?(urgente|importante|prioridad alta|con prioridad)$_e') != null;

  // Hora: «a las 5 y media de la tarde», «a las 17:30», «al mediodía», «a la una»…
  var hora = '';
  if (f.tomar('$_b(a |al )?(mediodia|medio dia)$_e') != null) {
    hora = '12:00';
  } else if (f.tomar('$_b(a la |a )?medianoche$_e') != null) {
    hora = '00:00';
  } else {
    int? h;
    var minutos = 0;
    var periodo = '';
    final larga = f.tomar('$_b(?:a las|a la|las|sobre las|tipo|para las)\\s+$_horaNum'
        '(?::(\\d{2})|\\s+y\\s+(media|cuarto)|\\s+(menos)\\s+cuarto)?'
        '(?:\\s*(de la manana|de la tarde|de la noche|en la manana|en la tarde|en la noche|'
        'am|pm|a\\.\\s?m\\.?|p\\.\\s?m\\.?|hrs|horas|h))?$_e');
    if (larga != null) {
      h = _numero(larga.group(1)!);
      minutos = int.tryParse(larga.group(2) ?? '') ?? 0;
      if (larga.group(3) == 'media') minutos = 30;
      if (larga.group(3) == 'cuarto') minutos = 15;
      if (larga.group(4) != null && h != null) {
        h -= 1;
        minutos = 45;
      }
      periodo = larga.group(5) ?? '';
    } else {
      final corta = f.tomar('$_b(\\d{1,2}):(\\d{2})(?:\\s*(am|pm|hrs|horas|h))?$_e');
      if (corta != null) {
        h = int.parse(corta.group(1)!);
        minutos = int.parse(corta.group(2)!);
        periodo = corta.group(3) ?? '';
      }
    }
    if (h != null) {
      final tarde = periodo.contains('tarde') || periodo.contains('noche') || periodo.startsWith('p');
      final manana = periodo.contains('manana') || periodo == 'am' || periodo.startsWith('a.');
      final formato24 = periodo == 'h' || periodo == 'hrs' || periodo == 'horas';
      if (tarde && h < 12) h += 12;
      if (manana && h == 12) h = 0;
      // Sin «de la mañana/tarde», de 1 a 7 se entiende de la tarde (horario de trabajo).
      if (!tarde && !manana && !formato24 && h >= 1 && h <= 7) h += 12;
      if (h >= 0 && h < 24 && minutos < 60) {
        hora = '${h.toString().padLeft(2, '0')}:${minutos.toString().padLeft(2, '0')}';
      }
    }
  }
  // «por la tarde» sin hora: no es una fecha (evita confundir «mañana» de «por la mañana»).
  f.tomar('$_b(por|en|de) la (manana|tarde|noche)$_e');

  // Fecha.
  DateTime? fecha;
  RegExpMatch? m;
  if ((m = f.tomar('$_b(para )?pasado manana$_e')) != null) {
    fecha = hoy.add(const Duration(days: 2));
  } else if ((m = f.tomar('$_b(para )?manana$_e')) != null) {
    fecha = hoy.add(const Duration(days: 1));
  } else if ((m = f.tomar('$_b(para )?hoy( mismo)?$_e')) != null) {
    fecha = hoy;
  } else if ((m = f.tomar('$_b(dentro de|en) (\\d{1,2}|${_numeros.keys.join('|')}) (dias?|semanas?)$_e')) != null) {
    final n = _numero(m!.group(2)!) ?? 0;
    fecha = hoy.add(Duration(days: m.group(3)!.startsWith('semana') ? n * 7 : n));
  } else if ((m = f.tomar('$_b(para )?(la semana que viene|la proxima semana|la semana proxima)$_e')) != null) {
    fecha = hoy.add(Duration(days: 8 - hoy.weekday)); // el lunes siguiente
  } else if ((m =
          f.tomar('$_b(para )?(el |este |esta )?(proximo |proxima )?(${_dias.join('|')})( que viene| proximo)?$_e')) !=
      null) {
    final objetivo = _dias.indexOf(m!.group(4)!) + 1;
    var dif = (objetivo - hoy.weekday) % 7;
    if (dif == 0) dif = 7; // «el miércoles» dicho un miércoles es el de la semana siguiente
    fecha = hoy.add(Duration(days: dif));
  } else if ((m = f.tomar('$_b(\\d{1,2})/(\\d{1,2})(?:/(\\d{2,4}))?$_e')) != null) {
    fecha = _armar(hoy, int.parse(m!.group(1)!), int.parse(m.group(2)!), m.group(3));
  } else if ((m = f.tomar('$_b(para )?(el )?(\\d{1,2}) de (${_meses.join('|')})(?: de(l)? (\\d{4}))?$_e')) != null) {
    fecha = _armar(hoy, int.parse(m!.group(3)!), _meses.indexOf(m.group(4)!) + 1, m.group(6));
  } else if ((m = f.tomar('$_b(para )?el (\\d{1,2})$_e')) != null) {
    final d = int.parse(m!.group(2)!);
    var mes = hoy.month, anio = hoy.year;
    if (d < hoy.day) {
      mes++;
      if (mes > 12) {
        mes = 1;
        anio++;
      }
    }
    fecha = _valida(anio, mes, d);
  }

  // Hora sin fecha: hoy, o mañana si esa hora ya pasó.
  if (fecha == null && hora.isNotEmpty) {
    final partes = hora.split(':');
    final cuando = DateTime(hoy.year, hoy.month, hoy.day, int.parse(partes[0]), int.parse(partes[1]));
    fecha = cuando.isAfter(ahora) ? hoy : hoy.add(const Duration(days: 1));
  }

  // Personas: «para Joss», «para Mateo y Ana».
  final elegidas = <String>[];
  if (personas.isNotEmpty) {
    final nombres = {for (final p in personas) _sinAcentos(p.toLowerCase()): p};
    final alternativa = nombres.keys.map(RegExp.escape).join('|');
    final grupo = f.tomar('$_b(para|con) ((?:$alternativa)(?:(?:\\s*,\\s*|\\s+y\\s+)(?:$alternativa))*)$_e');
    if (grupo != null) {
      for (final n in RegExp('(?:$alternativa)').allMatches(grupo.group(2)!)) {
        final nombre = nombres[n.group(0)!];
        if (nombre != null && !elegidas.contains(nombre)) elegidas.add(nombre);
      }
    }
  }

  return ResultadoDictado(
    tarea: _limpiar(f.original),
    fecha: fecha,
    hora: hora,
    personas: elegidas,
    urgente: urgente,
  );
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

DateTime? _valida(int anio, int mes, int dia) {
  if (mes < 1 || mes > 12 || dia < 1 || dia > 31) return null;
  final f = DateTime(anio, mes, dia);
  return f.month == mes ? f : null;
}

/// Quita espacios sobrantes y conectores que quedaron sueltos en los extremos, y pone mayúscula inicial.
String _limpiar(String s) {
  var t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
  final sueltos = RegExp(
      r'^[,.;:]+|^(?:y|e|el|la|los|las|de|del|a|al|para|que|en)\s+|\s+(?:y|e|el|la|los|las|de|del|a|al|para|que|en)$|[\s,.;:]+$',
      caseSensitive: false);
  String antes;
  do {
    antes = t;
    t = t.replaceAll(sueltos, '').trim();
  } while (t != antes);
  if (t.isEmpty) return t;
  return t[0].toUpperCase() + t.substring(1);
}
