import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/demande_affichage.dart';
import '../data/libelles.dart';
import '../domain/notifications_providers.dart';
import 'demande_form_screen.dart';

class MesDemandesScreen extends ConsumerWidget {
  const MesDemandesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demandes = ref.watch(mesDemandesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mes demandes')),
      body: demandes.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur : $err')),
        data: (liste) {
          if (liste.isEmpty) {
            return const Center(child: Text('Aucune demande pour le moment.'));
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
            children: [
              for (final d in liste)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CarteDemande(demande: d),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final resultat = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const DemandeFormScreen()),
          );
          if (resultat == true) {
            ref.invalidate(mesDemandesProvider);
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle demande'),
      ),
    );
  }
}

class _CarteDemande extends StatelessWidget {
  const _CarteDemande({required this.demande});

  final DemandeAffichage demande;

  @override
  Widget build(BuildContext context) {
    final MaterialColor couleur;
    final IconData icone;
    switch (demande.statut) {
      case 'validee':
        couleur = Colors.green;
        icone = Icons.check_circle_outline;
      case 'refusee':
        couleur = Colors.red;
        icone = Icons.cancel_outlined;
      default:
        couleur = Colors.orange;
        icone = Icons.hourglass_empty;
    }

    final estPermission = demande.categorie == CategorieDemande.permission;
    final categorieLabel = estPermission ? 'Permission' : 'Absence';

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
              color: (estPermission ? Colors.indigo : Colors.amber).shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              estPermission
                  ? Icons.assignment_outlined
                  : Icons.event_busy_outlined,
              size: 18,
              color: (estPermission ? Colors.indigo : Colors.amber).shade700,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '$categorieLabel · ${demande.dateDebut} au ${demande.dateFin}',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 2),
                Text(libelleType(demande.type),
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: couleur.shade50,
                borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, size: 12, color: couleur.shade900),
                const SizedBox(width: 4),
                Text(
                  libelleStatut(demande.statut),
                  style: TextStyle(
                      fontSize: 11,
                      color: couleur.shade900,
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
