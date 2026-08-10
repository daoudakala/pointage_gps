import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

import '../data/presence_queue_repository.dart';
import '../data/presence_repository.dart';

/// Vide la queue locale vers le backend. Déclenché par le retour de
/// connectivité, un timer périodique, et manuellement après chaque
/// écriture locale — cf. Architecture_Frontend, section 4.
class SyncService {
  SyncService(this._queueRepository, this._presenceRepository);

  final PresenceQueueRepository _queueRepository;
  final PresenceRepository _presenceRepository;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _timerPeriodique;
  bool _synchronisationEnCours = false;

  void demarrer() {
    _connectivitySub = Connectivity().onConnectivityChanged.listen((results) {
      if (!results.contains(ConnectivityResult.none)) {
        synchroniser();
      }
    });
    _timerPeriodique =
        Timer.periodic(const Duration(minutes: 15), (_) => synchroniser());
    synchroniser();
  }

  void arreter() {
    _connectivitySub?.cancel();
    _timerPeriodique?.cancel();
  }

  Future<void> synchroniser() async {
    if (_synchronisationEnCours) return;
    _synchronisationEnCours = true;

    try {
      final enAttente = await _queueRepository.enAttente();
      debugPrint(
          'SyncService: ${enAttente.length} pointage(s) en attente de synchronisation');
      for (final item in enAttente) {
        try {
          await _presenceRepository.envoyerPointage(
            clientEventId: item.clientEventId,
            zoneId: item.zoneId,
            latitude: item.latitude,
            longitude: item.longitude,
            precisionMetres: item.precisionMetres,
            horodatageLocal: item.horodatageLocal,
            viaConfirmationManuelle: item.viaConfirmationManuelle,
          );
          await _queueRepository.marquerSynchronise(item.clientEventId);
          debugPrint(
              'SyncService: ${item.clientEventId} synchronisé avec succès');
        } catch (e) {
          final details = e is DioException ? e.response?.data : null;
          debugPrint(
            'SyncService: échec pour ${item.clientEventId} (tentative ${item.tentatives + 1}) — $e'
            '${details != null ? " | détail: $details" : ""}',
          );
          await _queueRepository.marquerEchec(item.clientEventId, e.toString());
        }
      }
    } finally {
      _synchronisationEnCours = false;
    }
  }
}
