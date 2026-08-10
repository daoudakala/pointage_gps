class PresenceQueueItem {
  const PresenceQueueItem({
    required this.clientEventId,
    required this.zoneId,
    required this.latitude,
    required this.longitude,
    this.precisionMetres,
    this.viaConfirmationManuelle = false,
    required this.horodatageLocal,
    this.statutSync = 'pending',
    this.tentatives = 0,
    this.derniereErreur,
    required this.createdAt,
  });

  final String clientEventId;
  final String zoneId;
  final double latitude;
  final double longitude;
  final double? precisionMetres;
  final bool viaConfirmationManuelle;
  final DateTime horodatageLocal;
  final String statutSync;
  final int tentatives;
  final String? derniereErreur;
  final DateTime createdAt;

  Map<String, Object?> toMap() {
    return {
      'client_event_id': clientEventId,
      'zone_id': zoneId,
      'latitude': latitude,
      'longitude': longitude,
      'precision_metres': precisionMetres,
      'via_confirmation_manuelle': viaConfirmationManuelle ? 1 : 0,
      'horodatage_local': horodatageLocal.toIso8601String(),
      'statut_sync': statutSync,
      'tentatives': tentatives,
      'derniere_erreur': derniereErreur,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory PresenceQueueItem.fromMap(Map<String, Object?> map) {
    return PresenceQueueItem(
      clientEventId: map['client_event_id'] as String,
      zoneId: map['zone_id'] as String,
      latitude: map['latitude'] as double,
      longitude: map['longitude'] as double,
      precisionMetres: map['precision_metres'] as double?,
      viaConfirmationManuelle: (map['via_confirmation_manuelle'] as int) == 1,
      horodatageLocal: DateTime.parse(map['horodatage_local'] as String),
      statutSync: map['statut_sync'] as String,
      tentatives: map['tentatives'] as int,
      derniereErreur: map['derniere_erreur'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}