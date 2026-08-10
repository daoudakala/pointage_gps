class Congregation {
  const Congregation({required this.id, required this.nom});

  final String id;
  final String nom;

  factory Congregation.fromJson(Map<String, dynamic> json) {
    return Congregation(id: json['id'] as String, nom: json['nom'] as String);
  }
}