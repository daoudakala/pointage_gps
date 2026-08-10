import 'package:dio/dio.dart';

import 'presence.dart';
import 'zone_geofence.dart';

class PresenceRepository {
  PresenceRepository(this._dio);

  final Dio _dio;

  Future<List<ZoneGeofence>> getZonesActives() async {
    final response = await _dio.get('/api/v1/zones');
    final liste = response.data as List;
    return liste
        .map((json) => ZoneGeofence.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<void> creerZone({
    required String nom,
    required double latitude,
    required double longitude,
    required int rayonMetres,
  }) async {
    await _dio.post('/api/v1/zones', data: {
      'nom': nom,
      'latitude': latitude,
      'longitude': longitude,
      'rayonMetres': rayonMetres,
    });
  }

  Future<void> modifierZone(
    String id, {
    double? latitude,
    double? longitude,
    int? rayonMetres,
    bool? actif,
  }) async {
    await _dio.patch('/api/v1/zones/$id', data: {
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      if (rayonMetres != null) 'rayonMetres': rayonMetres,
      if (actif != null) 'actif': actif,
    });
  }

  Future<List<Presence>> historique(
      {String? dateDebut, String? dateFin}) async {
    final response = await _dio.get('/api/v1/presences', queryParameters: {
      if (dateDebut != null) 'dateDebut': dateDebut,
      if (dateFin != null) 'dateFin': dateFin,
    });
    final liste = response.data as List;
    return liste
        .map((json) => Presence.fromJson(json as Map<String, dynamic>))
        .toList();
  }

  Future<Presence?> presenceDuJour() async {
    final aujourdHui = DateTime.now().toIso8601String().substring(0, 10);
    final resultats =
        await historique(dateDebut: aujourdHui, dateFin: aujourdHui);
    return resultats.isEmpty ? null : resultats.first;
  }

  Future<void> envoyerPointage({
    required String clientEventId,
    required String zoneId,
    required double latitude,
    required double longitude,
    double? precisionMetres,
    required DateTime horodatageLocal,
    required bool viaConfirmationManuelle,
  }) async {
    final route = viaConfirmationManuelle
        ? '/api/v1/presences/confirmation-manuelle'
        : '/api/v1/presences';

    await _dio.post(route, data: {
      'clientEventId': clientEventId,
      'zoneId': zoneId,
      'latitude': latitude,
      'longitude': longitude,
      if (precisionMetres != null) 'precisionGpsMetres': precisionMetres,
      'horodatageLocal': horodatageLocal.toUtc().toIso8601String(),
    });
  }

  Future<void> saisieManuelle({
    required String userId,
    required String programmeId,
    required String date,
    required String heure,
  }) async {
    await _dio.post('/api/v1/presences/saisie-manuelle', data: {
      'userId': userId,
      'programmeId': programmeId,
      'date': date,
      'heure': heure,
    });
  }
}
