class OptionListe {
  const OptionListe({required this.id, required this.nom});

  final String id;
  final String nom;

  factory OptionListe.fromJson(Map<String, dynamic> json) {
    return OptionListe(id: json['id'] as String, nom: json['nom'] as String);
  }
}