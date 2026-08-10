class ServiteurStat {
  const ServiteurStat({
    required this.userId,
    required this.nom,
    required this.nombrePresences,
    required this.nombreRetards,
    required this.minutesRetardTotal,
    required this.absencesJustifiees,
    required this.absencesNonJustifiees,
    this.departementId,
    this.congregationId,
  });

  final String userId;
  final String nom;
  final int nombrePresences;
  final int nombreRetards;
  final int minutesRetardTotal;
  final int absencesJustifiees;
  final int absencesNonJustifiees;
  final String? departementId;
  final String? congregationId;

  factory ServiteurStat.fromJson(Map<String, dynamic> json) {
    int lireEntier(dynamic v) => v == null ? 0 : int.parse(v.toString());
    return ServiteurStat(
      userId: json['user_id'] as String,
      nom: json['nom'] as String,
      nombrePresences: lireEntier(json['nombre_presences']),
      nombreRetards: lireEntier(json['nombre_retards']),
      minutesRetardTotal: lireEntier(json['minutes_retard_total']),
      absencesJustifiees: lireEntier(json['absences_justifiees']),
      absencesNonJustifiees: lireEntier(json['absences_non_justifiees']),
      departementId: json['departement_id'] as String?,
      congregationId: json['congregation_id'] as String?,
    );
  }
}