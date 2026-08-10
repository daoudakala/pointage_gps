import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:uuid/uuid.dart';

import '../data/presence_queue_item.dart';
import '../data/presence_queue_repository.dart';
import '../data/zone_geofence.dart';

const _rayonTerreMetres = 6371000;
const _uuid = Uuid();

/// Surveille en continu la position et déclenche un événement de présence
/// quand l'utilisateur entre dans une zone active.
///
/// Choix assumé : pas de canal natif custom (Geofencing API Android /
/// Core Location iOS) — voir la discussion avant ce module. On utilise
/// `geolocator` avec un calcul de distance en Dart (même formule de
/// Haversine que côté backend, cf. fraud-detection.service.ts). Moins
/// robuste que l'API native quand l'app est tuée par le système, mais
/// fonctionne correctement en arrière-plan avec la permission "Toujours
/// autoriser", et le filet de sécurité (confirmation manuelle) couvre
/// les cas d'échec.
///
/// Limitation documentée : la détection de position simulée
/// (mock location) n'est pas implémentée côté client — `geolocator` ne
/// l'expose pas de façon fiable sur toutes les plateformes sans code
/// natif additionnel. Le champ `positionSimulee` n'est donc jamais
/// envoyé par le mobile ; la détection de fraude repose côté serveur sur
/// la cohérence de déplacement (vitesse), déjà en place.
class GeofenceService {
  GeofenceService(this._queueRepository);

  final PresenceQueueRepository _queueRepository;

  StreamSubscription<Position>? _subscription;
  List<ZoneGeofence> _zonesSurveillees = [];
  final Map<String, bool> _etatDansLaZone = {};

  Future<bool> demanderPermissions() async {
    var statut = await Geolocator.checkPermission();
    if (statut == LocationPermission.denied) {
      statut = await Geolocator.requestPermission();
    }
    if (statut == LocationPermission.deniedForever) {
      return false;
    }
    if (statut == LocationPermission.whileInUse) {
      final toujours = await Permission.locationAlways.request();
      return toujours.isGranted;
    }
    return statut == LocationPermission.always;
  }

  Future<bool> permissionArrierePlanAccordee() async {
    return Permission.locationAlways.isGranted;
  }

  void demarrer(List<ZoneGeofence> zones) {
    debugPrint('GeofenceService: démarrage avec ${zones.length} zone(s)');
    for (final z in zones) {
      debugPrint(
          'GeofenceService: zone "${z.nom}" lat=${z.latitude} lon=${z.longitude} rayon=${z.rayonMetres}m');
    }
    _zonesSurveillees = zones;
    _etatDansLaZone.clear();
    for (final zone in zones) {
      _etatDansLaZone[zone.id] = false;
    }

    _subscription?.cancel();
    _subscription = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen(
      _onPosition,
      onError: (e) =>
          debugPrint('GeofenceService: ERREUR sur le flux de position: $e'),
    );
  }

  void arreter() {
    _subscription?.cancel();
    _subscription = null;
  }

  Future<void> _onPosition(Position position) async {
    debugPrint(
      'GeofenceService: position reçue lat=${position.latitude} lon=${position.longitude} accuracy=${position.accuracy}',
    );
    debugPrint(
        'GeofenceService: ${_zonesSurveillees.length} zone(s) surveillée(s)');

    for (final zone in _zonesSurveillees) {
      final distance = _distanceMetres(
        position.latitude,
        position.longitude,
        zone.latitude,
        zone.longitude,
      );
      final estDansLaZone = distance <= zone.rayonMetres;
      final etaitDansLaZone = _etatDansLaZone[zone.id] ?? false;

      debugPrint(
        'GeofenceService: zone "${zone.nom}" distance=${distance.toStringAsFixed(1)}m rayon=${zone.rayonMetres}m dansLaZone=$estDansLaZone',
      );

      if (estDansLaZone && !etaitDansLaZone) {
      debugPrint('GeofenceService: ENTRÉE détectée dans "${zone.nom}" — enregistrement');
        await _enregistrerEvenement(zone, position);
      }
      _etatDansLaZone[zone.id] = estDansLaZone;
    }
  }

  Future<void> _enregistrerEvenement(
      ZoneGeofence zone, Position position) async {
    final item = PresenceQueueItem(
      clientEventId: _uuid.v4(),
      zoneId: zone.id,
      latitude: position.latitude,
      longitude: position.longitude,
      precisionMetres: position.accuracy,
      horodatageLocal: DateTime.now(),
      createdAt: DateTime.now(),
    );
    await _queueRepository.ajouter(item);
  }

  double _distanceMetres(double lat1, double lon1, double lat2, double lon2) {
    double toRad(double deg) => deg * math.pi / 180;
    final dLat = toRad(lat2 - lat1);
    final dLon = toRad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _rayonTerreMetres * c;
  }
}
