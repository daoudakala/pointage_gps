class Programme {
  const Programme({
    required this.id,
    required this.nom,
    required this.type,
    this.jourSemaine,
    this.date,
    required this.heureDebut,
    required this.heureFin,
    required this.zoneId,
  });

  final String id;
  final String nom;
  final String type; // 'fixe' | 'special'
  final int? jourSemaine; // 0=dimanche .. 6=samedi
  final String? date;
  final String heureDebut;
  final String heureFin;
  final String zoneId;

  factory Programme.fromJson(Map<String, dynamic> json) {
    return Programme(
      id: json['id'] as String,
      nom: json['nom'] as String,
      type: json['type'] as String,
      jourSemaine: json['jourSemaine'] as int?,
      date: json['date'] as String?,
      heureDebut: json['heureDebut'] as String,
      heureFin: json['heureFin'] as String,
      zoneId: json['zoneId'] as String,
    );
  }
}

const joursSemaine = [
  (0, 'Dimanche'),
  (1, 'Lundi'),
  (2, 'Mardi'),
  (3, 'Mercredi'),
  (4, 'Jeudi'),
  (5, 'Vendredi'),
  (6, 'Samedi'),
];

String libelleJour(int jour) => joursSemaine[jour].$2;