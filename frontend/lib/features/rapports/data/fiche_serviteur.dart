class PresenceDetail {
  const PresenceDetail({
    required this.date,
    required this.heureArrivee,
    required this.retardMinutes,
  });

  final String date;
  final String heureArrivee;
  final int retardMinutes;

  factory PresenceDetail.fromJson(Map<String, dynamic> json) {
    return PresenceDetail(
      date: json['date'] as String,
      heureArrivee: json['heureArrivee'] as String,
      retardMinutes: json['retardMinutes'] as int,
    );
  }
}

class FicheServiteur {
  const FicheServiteur({
    required this.presences,
    required this.absencesJustifiees,
    required this.absencesNonJustifiees,
  });

  final List<PresenceDetail> presences;
  final List<String> absencesJustifiees;
  final List<String> absencesNonJustifiees;

  factory FicheServiteur.fromJson(Map<String, dynamic> json) {
    final presencesJson = json['presences'] as List;
    return FicheServiteur(
      presences: presencesJson.map((p) => PresenceDetail.fromJson(p as Map<String, dynamic>)).toList(),
      absencesJustifiees: (json['absencesJustifiees'] as List).cast<String>(),
      absencesNonJustifiees: (json['absencesNonJustifiees'] as List).cast<String>(),
    );
  }
}