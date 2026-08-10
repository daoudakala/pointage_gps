class DashboardData {
  const DashboardData({
    required this.presencesTotal,
    required this.presencesNormales,
    required this.presencesSuspectes,
    required this.presencesValidees,
    required this.presencesRejetees,
    required this.presencesRetards,
    required this.absencesEnAttente,
    required this.absencesJustifiees,
    required this.absencesNonJustifiees,
    required this.permissionsEnAttente,
  });

  final int presencesTotal;
  final int presencesNormales;
  final int presencesSuspectes;
  final int presencesValidees;
  final int presencesRejetees;
  final int presencesRetards;
  final int absencesEnAttente;
  final int absencesJustifiees;
  final int absencesNonJustifiees;
  final int permissionsEnAttente;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final presences = json['presences'] as Map<String, dynamic>;
    final absences = json['absences'] as Map<String, dynamic>;
    final permissions = json['permissions'] as Map<String, dynamic>;
    return DashboardData(
      presencesTotal: presences['total'] as int,
      presencesNormales: presences['normales'] as int,
      presencesSuspectes: presences['suspectes'] as int,
      presencesValidees: presences['validees'] as int,
      presencesRejetees: presences['rejetees'] as int,
      presencesRetards: presences['retards'] as int,
      absencesEnAttente: absences['enAttente'] as int,
      absencesJustifiees: absences['justifiees'] as int,
      absencesNonJustifiees: absences['nonJustifiees'] as int,
      permissionsEnAttente: permissions['enAttente'] as int,
    );
  }
}