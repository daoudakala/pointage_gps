class RosterItem {
  const RosterItem({
    required this.userId,
    required this.nom,
    this.departementId,
    this.departementNom,
    this.heureArrivee,
    this.retardMinutes,
    this.statutFraude,
  });

  final String userId;
  final String nom;
  final String? departementId;
  final String? departementNom;
  final DateTime? heureArrivee;
  final int? retardMinutes;
  final String? statutFraude;

  bool get estArrive => heureArrivee != null;

  factory RosterItem.fromJson(Map<String, dynamic> json) {
    return RosterItem(
      userId: json['user_id'] as String,
      nom: json['nom'] as String,
      departementId: json['departement_id'] as String?,
      departementNom: json['departement_nom'] as String?,
      heureArrivee: json['heure_arrivee'] != null ? DateTime.parse(json['heure_arrivee'] as String) : null,
      retardMinutes: json['retard_minutes'] != null ? int.parse(json['retard_minutes'].toString()) : null,
      statutFraude: json['statut_fraude'] as String?,
    );
  }
}