import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../data/app_user.dart';
import '../data/departement.dart';
import '../data/equipe.dart';
import '../data/organisation_repository.dart';
import '../data/congregation.dart';

final organisationRepositoryProvider = Provider<OrganisationRepository>((ref) {
  return OrganisationRepository(ref.watch(dioProvider));
});

final departementsProvider = FutureProvider.autoDispose<List<Departement>>((ref) async {
  return ref.watch(organisationRepositoryProvider).departements();
});

final equipesProvider = FutureProvider.autoDispose<List<Equipe>>((ref) async {
  return ref.watch(organisationRepositoryProvider).equipes();
});

final congregationsProvider = FutureProvider.autoDispose<List<Congregation>>((ref) async {
  return ref.watch(organisationRepositoryProvider).congregations();
});
final utilisateursProvider = FutureProvider.autoDispose<List<AppUser>>((ref) async {
  return ref.watch(organisationRepositoryProvider).utilisateurs();
});