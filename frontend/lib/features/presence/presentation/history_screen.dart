import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_fr.dart';
import '../data/presence.dart';
import '../domain/presence_providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historique = ref.watch(historiqueProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Historique')),
      body: historique.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) =>
            Center(child: Text('Impossible de charger l\'historique : $err')),
        data: (presences) {
          if (presences.isEmpty) {
            return const Center(child: Text('Aucun pointage pour le moment.'));
          }

          final aLHeure = presences
              .where((p) => !p.estConfirmationManuelle && p.estALHeure)
              .length;
          final retards = presences
              .where((p) => !p.estConfirmationManuelle && !p.estALHeure)
              .length;
          final manuels =
              presences.where((p) => p.estConfirmationManuelle).length;

          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
            children: [
              Row(
                children: [
                  Expanded(
                    child: _PastilleResume(
                      valeur: aLHeure,
                      libelle: 'À l\'heure',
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
                      icon: Icons.schedule_outlined,
                    ),
                  ),
                  if (manuels > 0) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PastilleResume(
                        valeur: manuels,
                        libelle: 'Manuels',
                        couleur: Colors.blueGrey,
                        icon: Icons.touch_app_outlined,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              ...presences.map((p) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _CartePresence(presence: p),
                  )),
            ],
          );
        },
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
              style: TextStyle(fontSize: 10, color: couleur.shade800),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _CartePresence extends StatelessWidget {
  const _CartePresence({required this.presence});

  final Presence presence;

  @override
  Widget build(BuildContext context) {
    final String libelleStatut;
    final MaterialColor couleur;
    final IconData icone;

    if (presence.estConfirmationManuelle) {
      libelleStatut = 'Manuel';
      couleur = Colors.blueGrey;
      icone = Icons.touch_app_outlined;
    } else if (!presence.estALHeure) {
      libelleStatut = 'Retard';
      couleur = Colors.orange;
      icone = Icons.schedule_outlined;
    } else {
      libelleStatut = "À l'heure";
      couleur = Colors.green;
      icone = Icons.check_circle_outline;
    }

    final sousTitre = presence.estConfirmationManuelle
        ? 'Confirmation manuelle'
        : 'Arrivée à ${formatHeure(presence.heureArrivee)}'
            '${presence.retardMinutes > 0 ? " · ${formatDureeMinutes(presence.retardMinutes)} de retard" : ""}';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: couleur.shade50,
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icone, size: 18, color: couleur.shade700),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDateFr(DateTime.parse(presence.date)),
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 2),
                Text(sousTitre, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: couleur.shade50,
                borderRadius: BorderRadius.circular(20)),
            child: Text(
              libelleStatut,
              style: TextStyle(
                  fontSize: 11,
                  color: couleur.shade900,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
