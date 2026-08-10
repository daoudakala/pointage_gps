class AppUser {
  const AppUser({
    required this.id,
    required this.nom,
    required this.role,
    required this.statut,
    this.telephone,
    this.email,
    this.departementId,
    this.equipeId,
    this.congregationId,
  });

  final String id;
  final String nom;
  final String role;
  final String statut;
  final String? telephone;
  final String? email;
  final String? departementId;
  final String? equipeId;
  final String? congregationId;

  bool get enAttenteValidation => statut == 'en_attente_validation';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      id: json['id'] as String,
      nom: json['nom'] as String,
      role: json['role'] as String,
      statut: json['statut'] as String,
      telephone: json['telephone'] as String?,
      email: json['email'] as String?,
      departementId: json['departementId'] as String?,
      equipeId: json['equipeId'] as String?,
      congregationId: json['congregationId'] as String?,
    );
  }
}