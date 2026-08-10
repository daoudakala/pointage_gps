import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/dashboard_data.dart';
import '../data/rapports_repository.dart';
import '../data/roster_item.dart';

final rapportsRepositoryProvider = Provider<RapportsRepository>((ref) {
  return RapportsRepository(ref.watch(dioProvider));
});

final dashboardProvider = FutureProvider.autoDispose<DashboardData>((ref) async {
  return ref.watch(rapportsRepositoryProvider).dashboard();
});

final rosterDuJourProvider = FutureProvider.autoDispose<List<RosterItem>>((ref) async {
  return ref.watch(rapportsRepositoryProvider).rosterDuJour();
});