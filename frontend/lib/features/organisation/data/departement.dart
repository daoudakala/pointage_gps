class Departement {
  const Departement({
    required this.id,
    required this.nom,
    required this.heureArriveePrevue,
    required this.toleranceRetardMinutes,
  });

  final String id;
  final String nom;
  final String heureArriveePrevue;
  final int toleranceRetardMinutes;

  factory Departement.fromJson(Map<String, dynamic> json) {
    return Departement(
      id: json['id'] as String,
      nom: json['nom'] as String,
      heureArriveePrevue: json['heureArriveePrevue'] as String,
      toleranceRetardMinutes: json['toleranceRetardMinutes'] as int,
    );
  }
}