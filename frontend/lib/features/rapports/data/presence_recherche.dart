class PresenceRecherche {
  const PresenceRecherche({
    required this.id,
    required this.date,
    required this.heureArrivee,
    required this.statutFraude,
    required this.nom,
    this.telephone,
  });

  final String id;
  final String date;
  final DateTime heureArrivee;
  final String statutFraude;
  final String nom;
  final String? telephone;

  factory PresenceRecherche.fromJson(Map<String, dynamic> json) {
    return PresenceRecherche(
      id: json['id'] as String,
      date: (json['date'] as String).substring(0, 10),
      heureArrivee: DateTime.parse(json['heure_arrivee'] as String),
      statutFraude: json['statut_fraude'] as String,
      nom: json['nom'] as String,
      telephone: json['telephone'] as String?,
    );
  }
}