import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/programme.dart';
import '../data/programmes_repository.dart';

final programmesRepositoryProvider = Provider<ProgrammesRepository>((ref) {
  return ProgrammesRepository(ref.watch(dioProvider));
});

final programmesProvider = FutureProvider.autoDispose<List<Programme>>((ref) async {
  return ref.watch(programmesRepositoryProvider).lister();
});