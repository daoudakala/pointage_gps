import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/confirmation_manuelle_usecase.dart';
import '../data/presence.dart';
import '../data/presence_queue_repository.dart';
import '../data/presence_repository.dart';
import '../data/zone_geofence.dart';
import '../geofencing/geofence_service.dart';
import '../sync/sync_service.dart';

final presenceQueueRepositoryProvider = Provider<PresenceQueueRepository>((ref) {
  return PresenceQueueRepository();
});

final presenceRepositoryProvider = Provider<PresenceRepository>((ref) {
  return PresenceRepository(ref.watch(dioProvider));
});

final geofenceServiceProvider = Provider<GeofenceService>((ref) {
  return GeofenceService(ref.watch(presenceQueueRepositoryProvider));
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final service = SyncService(
    ref.watch(presenceQueueRepositoryProvider),
    ref.watch(presenceRepositoryProvider),
  );
  ref.onDispose(service.arreter);
  return service;
});

final confirmationManuelleProvider = Provider<ConfirmationManuelleUseCase>((ref) {
  return ConfirmationManuelleUseCase(ref.watch(presenceQueueRepositoryProvider));
});

final zonesActivesProvider = FutureProvider<List<ZoneGeofence>>((ref) async {
  return ref.watch(presenceRepositoryProvider).getZonesActives();
});

final presenceDuJourProvider = FutureProvider.autoDispose<Presence?>((ref) async {
  return ref.watch(presenceRepositoryProvider).presenceDuJour();
});

final historiqueProvider = FutureProvider.autoDispose<List<Presence>>((ref) async {
  return ref.watch(presenceRepositoryProvider).historique();
});

final nombreEnAttenteProvider = FutureProvider.autoDispose<int>((ref) async {
  return ref.watch(presenceQueueRepositoryProvider).nombreEnAttente();
});

final presenceLocaleNonSyncDuJourProvider = FutureProvider.autoDispose<bool>((ref) async {
  return ref.watch(presenceQueueRepositoryProvider).aUneEntreeDuJourNonSynchronisee();
});