class Equipe {
  const Equipe({
    required this.id,
    required this.nom,
    required this.departementId,
  });

  final String id;
  final String nom;
  final String departementId;

  factory Equipe.fromJson(Map<String, dynamic> json) {
    return Equipe(
      id: json['id'] as String,
      nom: json['nom'] as String,
      departementId: json['departementId'] as String,
    );
  }
}