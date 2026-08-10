class ZoneGeofence {
  const ZoneGeofence({
    required this.id,
    required this.nom,
    required this.latitude,
    required this.longitude,
    required this.rayonMetres,
  });

  final String id;
  final String nom;
  final double latitude;
  final double longitude;
  final int rayonMetres;

  factory ZoneGeofence.fromJson(Map<String, dynamic> json) {
    return ZoneGeofence(
      id: json['id'] as String,
      nom: json['nom'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      rayonMetres: json['rayonMetres'] as int,
    );
  }
}