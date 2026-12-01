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

/// Lista de personas y las reglas que dependen de ella (a quién pertenece un pendiente).
class Personal {
  const Personal(this.personas);

  static const base = Personal(Persona.base);
  static const compartidas = 'Compartidas';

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

  /// Una sola persona del personal entre los responsables = es suya. Dos o más, o ninguna = Compartidas.
  String grupoDe(List<String> responsables) {
    final ps = involucradas(responsables);
    return ps.length == 1 ? ps.first.nombre : compartidas;
  }

  /// Posición de la persona (para elegir su color); -1 si no está.
  int indiceDe(String nombre) => personas.indexWhere((p) => p.nombre == nombre);
}
