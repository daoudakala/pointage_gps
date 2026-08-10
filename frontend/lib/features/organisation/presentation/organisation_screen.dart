import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_user.dart';
import '../data/congregation.dart';
import '../data/departement.dart';
import '../data/equipe.dart';
import '../domain/organisation_providers.dart';

/// Affiche la liste des membres correspondant au filtre donné — utilisé
/// aussi bien pour "membres d'un département" que "membres d'une équipe".
/// Les comptes en attente de validation ne sont volontairement pas
/// affichés ici : cette vue répond à "qui est dans cette équipe", pas
/// "qui est en train d'être ajouté".
Future<void> _afficherMembres(
  BuildContext context,
  WidgetRef ref, {
  required String titre,
  required bool Function(AppUser) filtre,
}) async {
  List<AppUser> tousLesUtilisateurs;
  try {
    tousLesUtilisateurs = await ref.read(utilisateursProvider.future);
  } catch (e) {
    debugPrint('Erreur chargement utilisateurs (membres): $e');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Impossible de charger les membres. Réessaie.')),
      );
    }
    return;
  }

  final membres = tousLesUtilisateurs
      .where((u) => !u.enAttenteValidation && filtre(u))
      .toList();

  if (!context.mounted) return;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.85,
      expand: false,
      builder: (sheetContext, scrollController) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titre, style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('${membres.length} membre(s)',
                style: Theme.of(sheetContext).textTheme.bodySmall),
            const SizedBox(height: 12),
            Expanded(
              child: membres.isEmpty
                  ? const Center(child: Text('Aucun membre pour le moment.'))
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: membres.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final m = membres[index];
                        final initiale =
                            m.nom.isNotEmpty ? m.nom[0].toUpperCase() : '?';
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                Theme.of(context).colorScheme.primaryContainer,
                            child: Text(initiale,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer)),
                          ),
                          title: Text(m.nom),
                          subtitle: Text(m.telephone ?? m.email ?? ''),
                          trailing: Text(m.role,
                              style: Theme.of(context).textTheme.bodySmall),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}

class OrganisationScreen extends ConsumerWidget {
  const OrganisationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departements = ref.watch(departementsProvider);
    final equipes = ref.watch(equipesProvider);
    final congregations = ref.watch(congregationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Organisation')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(departementsProvider);
          ref.invalidate(equipesProvider);
          ref.invalidate(congregationsProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
          children: [
            _EnTeteSection(
              icon: Icons.corporate_fare_outlined,
              couleur: Colors.indigo,
              titre: 'Départements',
              onAjouter: () => _ouvrirFormulaireDepartement(context, ref),
            ),
            const SizedBox(height: 8),
            departements.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text('Erreur : $err'),
              data: (liste) {
                if (liste.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Aucun département pour le moment.'),
                  );
                }
                return Column(
                  children: liste
                      .map((d) => _CarteDepartement(departement: d))
                      .toList(),
                );
              },
            ),
            const SizedBox(height: 24),
            _EnTeteSection(
              icon: Icons.groups_outlined,
              couleur: Colors.blue,
              titre: 'Équipes',
              onAjouter: () => _ouvrirFormulaireEquipe(
                  context, ref, departements.valueOrNull ?? []),
            ),
            const SizedBox(height: 8),
            equipes.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text('Erreur : $err'),
              data: (liste) {
                if (liste.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Aucune équipe pour le moment.'),
                  );
                }
                return Column(
                    children:
                        liste.map((e) => _CarteEquipe(equipe: e)).toList());
              },
            ),
            const SizedBox(height: 24),
            _EnTeteSection(
              icon: Icons.location_city_outlined,
              couleur: Colors.teal,
              titre: 'Congrégations',
              onAjouter: () => _ouvrirFormulaireCongregation(context, ref),
            ),
            const SizedBox(height: 8),
            congregations.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text('Erreur : $err'),
              data: (liste) {
                if (liste.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Aucune congrégation pour le moment.'),
                  );
                }
                return Column(
                    children: liste
                        .map((c) => _CarteCongregation(congregation: c))
                        .toList());
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrirFormulaireCongregation(
      BuildContext context, WidgetRef ref) async {
    final nomController = TextEditingController();
    String? erreur;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Nouvelle congrégation'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomController,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              if (erreur != null) ...[
                const SizedBox(height: 8),
                Text(erreur!,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                if (nomController.text.trim().isEmpty) {
                  setState(() => erreur = 'Le nom est requis.');
                  return;
                }
                try {
                  await ref
                      .read(organisationRepositoryProvider)
                      .creerCongregation(nom: nomController.text.trim());
                  ref.invalidate(congregationsProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (e) {
                  debugPrint('Erreur création congrégation: $e');
                  setState(
                      () => erreur = 'Impossible de créer cette congrégation.');
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrirFormulaireDepartement(
      BuildContext context, WidgetRef ref) async {
    final nomController = TextEditingController();
    final heureController = TextEditingController(text: '07:00');
    final toleranceController = TextEditingController(text: '10');
    String? erreur;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Nouveau département'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomController,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: heureController,
                decoration: const InputDecoration(
                  labelText: 'Heure d\'arrivée prévue',
                  hintText: 'HH:MM',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: toleranceController,
                decoration:
                    const InputDecoration(labelText: 'Tolérance (minutes)'),
                keyboardType: TextInputType.number,
              ),
              if (erreur != null) ...[
                const SizedBox(height: 8),
                Text(erreur!,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                if (nomController.text.trim().isEmpty) {
                  setState(() => erreur = 'Le nom est requis.');
                  return;
                }
                try {
                  await ref
                      .read(organisationRepositoryProvider)
                      .creerDepartement(
                        nom: nomController.text.trim(),
                        heureArriveePrevue: heureController.text.trim(),
                        toleranceRetardMinutes:
                            int.tryParse(toleranceController.text.trim()),
                      );
                  ref.invalidate(departementsProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (e) {
                  debugPrint('Erreur création département: $e');
                  setState(() => erreur =
                      "Impossible de créer ce département. Vérifie le format de l'heure (HH:MM).");
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _ouvrirFormulaireEquipe(
    BuildContext context,
    WidgetRef ref,
    List<Departement> departementsDisponibles,
  ) async {
    if (departementsDisponibles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Crée d\'abord un département.')),
      );
      return;
    }

    final nomController = TextEditingController();
    String departementSelectionne = departementsDisponibles.first.id;
    String? erreur;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Nouvelle équipe'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomController,
                decoration: const InputDecoration(labelText: 'Nom'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: departementSelectionne,
                decoration: const InputDecoration(labelText: 'Département'),
                items: departementsDisponibles
                    .map((d) =>
                        DropdownMenuItem(value: d.id, child: Text(d.nom)))
                    .toList(),
                onChanged: (v) => setState(
                    () => departementSelectionne = v ?? departementSelectionne),
              ),
              if (erreur != null) ...[
                const SizedBox(height: 8),
                Text(erreur!,
                    style: TextStyle(
                        color: Theme.of(dialogContext).colorScheme.error)),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                if (nomController.text.trim().isEmpty) {
                  setState(() => erreur = 'Le nom est requis.');
                  return;
                }
                try {
                  await ref.read(organisationRepositoryProvider).creerEquipe(
                        nom: nomController.text.trim(),
                        departementId: departementSelectionne,
                      );
                  ref.invalidate(equipesProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (e) {
                  debugPrint('Erreur création équipe: $e');
                  setState(() => erreur = 'Impossible de créer cette équipe.');
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EnTeteSection extends StatelessWidget {
  const _EnTeteSection({
    required this.icon,
    required this.couleur,
    required this.titre,
    required this.onAjouter,
  });

  final IconData icon;
  final MaterialColor couleur;
  final String titre;
  final VoidCallback onAjouter;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: couleur.shade700),
            const SizedBox(width: 6),
            Text(titre,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
        TextButton.icon(
          onPressed: onAjouter,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Ajouter'),
        ),
      ],
    );
  }
}

class _CarteDepartement extends ConsumerWidget {
  const _CarteDepartement({required this.departement});

  final Departement departement;

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce département ?'),
        content: Text('"${departement.nom}" sera définitivement supprimé.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await ref
          .read(organisationRepositoryProvider)
          .supprimerDepartement(departement.id);
      ref.invalidate(departementsProvider);
    } on DioException catch (e) {
      final message =
          e.response?.data is Map ? e.response?.data['message'] : null;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(message?.toString() ?? 'Suppression impossible.')),
        );
      }
    } catch (e) {
      debugPrint('Erreur suppression département: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suppression impossible. Réessaie.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _afficherMembres(
                context,
                ref,
                titre: 'Membres — ${departement.nom}',
                filtre: (u) => u.departementId == departement.id,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                          color: Colors.indigo.shade50,
                          borderRadius: BorderRadius.circular(8)),
                      child: Icon(Icons.corporate_fare_outlined,
                          size: 16, color: Colors.indigo.shade700),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(departement.nom,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13)),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${departement.heureArriveePrevue} · ±${departement.toleranceRetardMinutes}min',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () => _supprimer(context, ref),
            tooltip: 'Supprimer',
          ),
        ],
      ),
    );
  }
}

class _CarteEquipe extends ConsumerWidget {
  const _CarteEquipe({required this.equipe});

  final Equipe equipe;

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette équipe ?'),
        content: Text('"${equipe.nom}" sera définitivement supprimée.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await ref.read(organisationRepositoryProvider).supprimerEquipe(equipe.id);
      ref.invalidate(equipesProvider);
    } catch (e) {
      debugPrint('Erreur suppression équipe: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suppression impossible. Réessaie.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _afficherMembres(
                context,
                ref,
                titre: 'Membres — ${equipe.nom}',
                filtre: (u) => u.equipeId == equipe.id,
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8)),
                      child: Icon(Icons.groups_outlined,
                          size: 16, color: Colors.blue.shade700),
                    ),
                    const SizedBox(width: 10),
                    Text(equipe.nom,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: () => _supprimer(context, ref),
            tooltip: 'Supprimer',
          ),
        ],
      ),
    );
  }
}

class _CarteCongregation extends StatelessWidget {
  const _CarteCongregation({required this.congregation});

  final Congregation congregation;

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette congrégation ?'),
        content: Text('"${congregation.nom}" sera définitivement supprimée.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await ref
          .read(organisationRepositoryProvider)
          .supprimerCongregation(congregation.id);
      ref.invalidate(congregationsProvider);
    } catch (e) {
      debugPrint('Erreur suppression congrégation: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suppression impossible. Réessaie.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer(
      builder: (context, ref, _) => Container(
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _afficherMembres(
                  context,
                  ref,
                  titre: 'Membres — ${congregation.nom}',
                  filtre: (u) => u.congregationId == congregation.id,
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                            color: Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(8)),
                        child: Icon(Icons.location_city_outlined,
                            size: 16, color: Colors.teal.shade700),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(congregation.nom,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _supprimer(context, ref),
              tooltip: 'Supprimer',
            ),
          ],
        ),
      ),
    );
  }
}
