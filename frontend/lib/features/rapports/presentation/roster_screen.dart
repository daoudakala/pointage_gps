import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_fr.dart';
import '../../auth/domain/auth_provider.dart';
import '../../organisation/domain/organisation_providers.dart';
import '../data/roster_item.dart';
import '../domain/rapports_providers.dart';

const _sansDepartement = '__sans_departement__';

(Color fond, Color texte, IconData icon, String libelle) _statutServiteur(
    RosterItem item) {
  if (!item.estArrive) {
    return (
      Colors.grey.shade100,
      Colors.grey.shade700,
      Icons.schedule_outlined,
      'Pas encore arrivé'
    );
  }
  if (item.statutFraude == 'suspect') {
    return (
      Colors.orange.shade100,
      Colors.orange.shade900,
      Icons.warning_amber_outlined,
      'Suspect'
    );
  }
  if (item.statutFraude == 'rejete') {
    return (
      Colors.red.shade100,
      Colors.red.shade900,
      Icons.cancel_outlined,
      'Rejeté'
    );
  }
  if ((item.retardMinutes ?? 0) > 0) {
    return (
      Colors.orange.shade100,
      Colors.orange.shade900,
      Icons.hourglass_bottom_outlined,
      '${formatDureeMinutes(item.retardMinutes ?? 0)} de retard',
    );
  }
  return (
    Colors.green.shade100,
    Colors.green.shade900,
    Icons.check_circle_outline,
    "À l'heure"
  );
}

class RosterScreen extends ConsumerStatefulWidget {
  const RosterScreen({super.key});

  @override
  ConsumerState<RosterScreen> createState() => _RosterScreenState();
}

class _RosterScreenState extends ConsumerState<RosterScreen> {
  String? _filtreDepartementId;

  @override
  Widget build(BuildContext context) {
    final roster = ref.watch(rosterDuJourProvider);
    final departements = ref.watch(departementsProvider);
    final session = ref.watch(authProvider);
    final afficherFiltre = session.role == 'admin';

    return Scaffold(
      appBar: AppBar(title: const Text('Présences du jour')),
      body: Column(
        children: [
          if (afficherFiltre)
            departements.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (liste) => Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Toutes'),
                        selected: _filtreDepartementId == null,
                        onSelected: (_) =>
                            setState(() => _filtreDepartementId = null),
                      ),
                      const SizedBox(width: 8),
                      for (final d in liste) ...[
                        ChoiceChip(
                          label: Text(d.nom),
                          selected: _filtreDepartementId == d.id,
                          onSelected: (_) =>
                              setState(() => _filtreDepartementId = d.id),
                        ),
                        const SizedBox(width: 8),
                      ],
                      ChoiceChip(
                        label: const Text('Sans département'),
                        selected: _filtreDepartementId == _sansDepartement,
                        onSelected: (_) => setState(
                            () => _filtreDepartementId = _sansDepartement),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async => ref.invalidate(rosterDuJourProvider),
              child: roster.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(child: Text('Erreur : $err')),
                data: (liste) {
                  final filtree = _filtreDepartementId == null
                      ? liste
                      : liste.where((item) {
                          if (_filtreDepartementId == _sansDepartement) {
                            return item.departementId == null;
                          }
                          return item.departementId == _filtreDepartementId;
                        }).toList();

                  if (filtree.isEmpty) {
                    return const Center(
                        child: Text('Aucun serviteur pour ce filtre.'));
                  }

                  final presents = filtree.where((i) => i.estArrive).length;
                  final retards = filtree
                      .where((i) => i.estArrive && (i.retardMinutes ?? 0) > 0)
                      .length;
                  final enAttente = filtree.length - presents;

                  final groupes = <String, List<RosterItem>>{};
                  for (final item in filtree) {
                    final cle = item.departementNom ?? 'Sans département';
                    groupes.putIfAbsent(cle, () => []).add(item);
                  }
                  final clesTriees = groupes.keys.toList()
                    ..sort(
                        (a, b) => a == 'Sans département' ? 1 : a.compareTo(b));

                  return ListView(
                    padding: EdgeInsets.fromLTRB(
                        16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _PastilleResume(
                              valeur: presents,
                              libelle: 'Présents',
                              couleur: Colors.green,
                              icon: Icons.check_circle_outline,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PastilleResume(
                              valeur: retards,
                              libelle: 'Retards',
                              couleur: Colors.orange,
                              icon: Icons.hourglass_bottom_outlined,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _PastilleResume(
                              valeur: enAttente,
                              libelle: 'En attente',
                              couleur: Colors.grey,
                              icon: Icons.schedule_outlined,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      for (final cle in clesTriees) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              Icon(Icons.corporate_fare_outlined,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.primary),
                              const SizedBox(width: 6),
                              Text(cle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700)),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text('${groupes[cle]!.length}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ),
                            ],
                          ),
                        ),
                        ...groupes[cle]!
                            .map((item) => _LigneServiteur(item: item)),
                        const SizedBox(height: 12),
                      ],
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PastilleResume extends StatelessWidget {
  const _PastilleResume({
    required this.valeur,
    required this.libelle,
    required this.couleur,
    required this.icon,
  });

  final int valeur;
  final String libelle;
  final MaterialColor couleur;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
          color: couleur.shade50, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Icon(icon, size: 18, color: couleur.shade700),
          const SizedBox(height: 4),
          Text('$valeur',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: couleur.shade900)),
          Text(libelle,
              style: TextStyle(fontSize: 10, color: couleur.shade800)),
        ],
      ),
    );
  }
}

class _LigneServiteur extends StatelessWidget {
  const _LigneServiteur({required this.item});

  final RosterItem item;

  @override
  Widget build(BuildContext context) {
    final (couleurFond, couleurTexte, icon, libelle) = _statutServiteur(item);
    final initiale = item.nom.isNotEmpty ? item.nom[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: couleurFond,
            child: Text(
              initiale,
              style: TextStyle(
                  color: couleurTexte,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nom,
                    style: const TextStyle(
                        fontWeight: FontWeight.w500, fontSize: 13)),
                if (item.estArrive)
                  Text('Arrivée à ${formatHeure(item.heureArrivee!)}',
                      style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: couleurFond, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: couleurTexte),
                const SizedBox(width: 4),
                Text(
                  libelle,
                  style: TextStyle(
                      fontSize: 11,
                      color: couleurTexte,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
