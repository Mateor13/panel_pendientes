import 'persona.dart';

String _norm(String s) {
  const de = 'áàäâéèëêíìïîóòöôúùüûñ';
  const a = 'aaaaeeeeiiiioooouuuun';
  final b = StringBuffer();
  for (final c in s.toLowerCase().runes) {
    final ch = String.fromCharCode(c);
    final i = de.indexOf(ch);
    b.write(i >= 0 ? a[i] : ch);
  }
  return b.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// Lista de personas y las reglas que dependen de ella (a quién pertenece un pendiente, en qué hoja va).
class Personal {
  const Personal(this.personas);

  static const base = Personal(Persona.base);
  static const compartidas = 'Compartidas';
  static const hojaEquipo = 'EQUIPO DINAMITA';

  final List<Persona> personas;

  List<String> get nombres => personas.map((p) => p.nombre).toList();

  /// "Mateo Torres" y "Mateo" son Mateo; "Anais" no es "Ana".
  static bool coincide(String responsable, String persona) {
    final r = _norm(responsable), q = _norm(persona);
    return r == q || r.startsWith('$q ');
  }

  Persona? de(String responsable) {
    for (final p in personas) {
      if (coincide(responsable, p.nombre)) return p;
    }
    return null;
  }

  List<Persona> involucradas(List<String> responsables) {
    final out = <Persona>[];
    for (final r in responsables) {
      final p = de(r);
      if (p != null && !out.contains(p)) out.add(p);
    }
    return out;
  }

  String tabDe(Persona p) {
    if (p == Persona.mateo) return 'MATEO';
    if (p == Persona.joss) return 'JOSS';
    return p.nombre.toUpperCase();
  }

  /// Dos o más del personal juntas = Compartidas. Una sola = de ella. Ninguna: por la pestaña de origen.
  String grupoDe(List<String> responsables, String hoja) {
    final ps = involucradas(responsables);
    if (ps.length >= 2) return compartidas;
    if (ps.length == 1) return ps.first.nombre;
    for (final p in personas) {
      if (tabDe(p) == hoja.toUpperCase()) return p.nombre;
    }
    return compartidas;
  }

  /// Hoja donde se guarda un pendiente nuevo.
  String hojaPara(List<Persona> responsables) {
    if (responsables.length >= 2) return hojaEquipo;
    return responsables.length == 1 ? tabDe(responsables.first) : 'MATEO';
  }

  /// Posición de la persona (para elegir su color); -1 si no está.
  int indiceDe(String nombre) => personas.indexWhere((p) => p.nombre == nombre);
}
