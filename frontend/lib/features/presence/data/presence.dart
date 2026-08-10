class Presence {
  const Presence({
    required this.id,
    required this.date,
    required this.heureArrivee,
    required this.statutFraude,
    required this.modeValidation,
    required this.retardMinutes,
  });

  final String id;
  final String date;
  final DateTime heureArrivee;
  final String statutFraude;
  final String modeValidation;
  final int retardMinutes;

  bool get estALHeure => retardMinutes == 0;
  bool get estConfirmationManuelle => modeValidation == 'confirmation_manuelle';

  factory Presence.fromJson(Map<String, dynamic> json) {
    return Presence(
      id: json['id'] as String,
      date: json['date'] as String,
      heureArrivee: DateTime.parse(json['heureArrivee'] as String),
      statutFraude: json['statutFraude'] as String,
      modeValidation: json['modeValidation'] as String,
      retardMinutes: json['retardMinutes'] as int,
    );
  }
}