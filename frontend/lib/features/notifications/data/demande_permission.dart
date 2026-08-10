class DemandePermission {
  const DemandePermission({
    required this.id,
    required this.type,
    required this.dateDebut,
    required this.dateFin,
    required this.motif,
    required this.statut,
    this.commentaireResponsable,
    this.userId,
    this.nom,
  });

  final String id;
  final String type;
  final String dateDebut;
  final String dateFin;
  final String motif;
  final String statut;
  final String? commentaireResponsable;
  final String? userId;
  final String? nom;

  factory DemandePermission.fromJson(Map<String, dynamic> json) {
    return DemandePermission(
      id: json['id'] as String,
      type: json['type'] as String,
      dateDebut: json['dateDebut'] as String,
      dateFin: json['dateFin'] as String,
      motif: json['motif'] as String,
      statut: json['statut'] as String,
      commentaireResponsable: json['commentaireResponsable'] as String?,
      userId: json['userId'] as String?,
      nom: json['nom'] as String?,
    );
  }
}