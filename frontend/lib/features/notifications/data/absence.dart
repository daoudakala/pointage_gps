class Absence {
  const Absence({
    required this.id,
    required this.type,
    required this.dateDebut,
    required this.dateFin,
    required this.statut,
    this.motif,
    this.userId,
    this.nom,
  });

  final String id;
  final String type;
  final String dateDebut;
  final String dateFin;
  final String statut;
  final String? motif;
  final String? userId;
  final String? nom;

  factory Absence.fromJson(Map<String, dynamic> json) {
    return Absence(
      id: json['id'] as String,
      type: json['type'] as String,
      dateDebut: json['dateDebut'] as String,
      dateFin: json['dateFin'] as String,
      statut: json['statut'] as String,
      motif: json['motif'] as String?,
      userId: json['userId'] as String?,
      nom: json['nom'] as String?,
    );
  }
}