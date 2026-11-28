class ChecklistItem {
  const ChecklistItem({required this.texto, required this.hecho});

  final String texto;
  final bool hecho;

  ChecklistItem copyWith({String? texto, bool? hecho}) =>
      ChecklistItem(texto: texto ?? this.texto, hecho: hecho ?? this.hecho);
}
