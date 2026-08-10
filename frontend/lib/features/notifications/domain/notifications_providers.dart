import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/absence.dart';
import '../data/app_notification.dart';
import '../data/demande_affichage.dart';
import '../data/demande_permission.dart';
import '../data/notifications_repository.dart';

final notificationsRepositoryProvider = Provider<NotificationsRepository>((ref) {
  return NotificationsRepository(ref.watch(dioProvider));
});

final mesNotificationsProvider = FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  return ref.watch(notificationsRepositoryProvider).mesNotifications();
});

final mesDemandesProvider = FutureProvider.autoDispose<List<DemandeAffichage>>((ref) async {
  final repository = ref.watch(notificationsRepositoryProvider);
  final results = await Future.wait([repository.mesAbsences(), repository.mesPermissions()]);
  final absences = results[0] as List<Absence>;
  final permissions = results[1] as List<DemandePermission>;

  final combinees = [
    ...absences.map(DemandeAffichage.depuisAbsence),
    ...permissions.map(DemandeAffichage.depuisPermission),
  ];
  combinees.sort((a, b) => b.dateDebut.compareTo(a.dateDebut));
  return combinees;
});

final absencesEnAttenteProvider = FutureProvider.autoDispose<List<Absence>>((ref) async {
  return ref.watch(notificationsRepositoryProvider).absencesEnAttente();
});

final permissionsEnAttenteProvider = FutureProvider.autoDispose<List<DemandePermission>>((ref) async {
  return ref.watch(notificationsRepositoryProvider).permissionsEnAttente();
});