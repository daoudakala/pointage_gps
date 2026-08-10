import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../presence/data/zone_geofence.dart';
import '../../presence/domain/presence_providers.dart';
import '../data/programme.dart';
import '../domain/programmes_providers.dart';

enum _CategorieProgramme { fixe, special }

class ProgrammesScreen extends ConsumerWidget {
  const ProgrammesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final programmes = ref.watch(programmesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Programmes')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(programmesProvider),
        child: programmes.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Erreur : $err')),
          data: (liste) {
            if (liste.isEmpty) {
              return const Center(child: Text('Aucun programme pour le moment.'));
            }
            final fixes = liste.where((p) => p.type == 'fixe').toList();
            final speciaux = liste.where((p) => p.type == 'special').toList();
            return ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _PastilleResume(
                        valeur: fixes.length,
                        libelle: 'Fixes',
                        couleur: Colors.cyan,
                        icon: Icons.repeat,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PastilleResume(
                        valeur: speciaux.length,
                        libelle: 'Spéciaux',
                        couleur: Colors.deepPurple,
                        icon: Icons.event,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (fixes.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.repeat, size: 18, color: Colors.cyan.shade700),
                      const SizedBox(width: 6),
                      Text('Programmes fixes',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...fixes.map((p) => _CarteProgramme(programme: p)),
                  const SizedBox(height: 16),
                ],
                if (speciaux.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.event, size: 18, color: Colors.deepPurple.shade700),
                      const SizedBox(width: 6),
                      Text('Programmes spéciaux',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...speciaux.map((p) => _CarteProgramme(programme: p)),
                ],
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ouvrirFormulaire(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nouveau programme'),
      ),
    );
  }

  Future<void> _ouvrirFormulaire(BuildContext context, WidgetRef ref) async {
    List<ZoneGeofence> zones;
    try {
      zones = await ref.read(zonesActivesProvider.future);
    } catch (e) {
      debugPrint('Erreur chargement zones (programme): $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de charger les zones. Réessaie.')),
        );
      }
      return;
    }
    if (zones.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Crée d\'abord une zone dans "Zones de pointage".')),
        );
      }
      return;
    }

    final nomController = TextEditingController();
    _CategorieProgramme categorie = _CategorieProgramme.fixe;
    int jourSemaine = 0;
    DateTime? dateSpeciale;
    TimeOfDay? heureDebut;
    TimeOfDay? heureFin;
    String zoneId = zones.first.id;
    String? erreur;

    String fmtHeure(TimeOfDay t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Nouveau programme'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<_CategorieProgramme>(
                  segments: const [
                    ButtonSegment(value: _CategorieProgramme.fixe, label: Text('Fixe'), icon: Icon(Icons.repeat, size: 16)),
                    ButtonSegment(value: _CategorieProgramme.special, label: Text('Spécial'), icon: Icon(Icons.event, size: 16)),
                  ],
                  selected: {categorie},
                  onSelectionChanged: (s) => setState(() => categorie = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nomController,
                  decoration: const InputDecoration(labelText: 'Nom'),
                ),
                const SizedBox(height: 12),
                if (categorie == _CategorieProgramme.fixe)
                  DropdownButtonFormField<int>(
                    value: jourSemaine,
                    decoration: const InputDecoration(labelText: 'Jour de la semaine'),
                    items: joursSemaine
                        .map((j) => DropdownMenuItem(value: j.$1, child: Text(j.$2)))
                        .toList(),
                    onChanged: (v) => setState(() => jourSemaine = v ?? jourSemaine),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () async {
                      final choisie = await showDatePicker(
                        context: dialogContext,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 730)),
                      );
                      if (choisie != null) setState(() => dateSpeciale = choisie);
                    },
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text(
                      dateSpeciale == null
                          ? 'Choisir la date'
                          : dateSpeciale!.toIso8601String().substring(0, 10),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final choisie = await showTimePicker(
                            context: dialogContext,
                            initialTime: heureDebut ?? const TimeOfDay(hour: 8, minute: 0),
                          );
                          if (choisie != null) setState(() => heureDebut = choisie);
                        },
                        icon: const Icon(Icons.access_time, size: 14),
                        label: Text(heureDebut == null ? 'Début' : fmtHeure(heureDebut!)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final choisie = await showTimePicker(
                            context: dialogContext,
                            initialTime: heureFin ?? const TimeOfDay(hour: 10, minute: 0),
                          );
                          if (choisie != null) setState(() => heureFin = choisie);
                        },
                        icon: const Icon(Icons.access_time, size: 14),
                        label: Text(heureFin == null ? 'Fin' : fmtHeure(heureFin!)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: zoneId,
                  decoration: const InputDecoration(labelText: 'Lieu (zone)'),
                  items: zones.map((z) => DropdownMenuItem(value: z.id, child: Text(z.nom))).toList(),
                  onChanged: (v) => setState(() => zoneId = v ?? zoneId),
                ),
                if (erreur != null) ...[
                  const SizedBox(height: 8),
                  Text(erreur!, style: TextStyle(color: Theme.of(dialogContext).colorScheme.error)),
                ],
              ],
            ),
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
                if (heureDebut == null || heureFin == null) {
                  setState(() => erreur = 'Renseigne les heures de début et de fin.');
                  return;
                }
                if (categorie == _CategorieProgramme.special && dateSpeciale == null) {
                  setState(() => erreur = 'Choisis une date pour ce programme spécial.');
                  return;
                }

                try {
                  if (categorie == _CategorieProgramme.fixe) {
                    await ref.read(programmesRepositoryProvider).creerFixe(
                          nom: nomController.text.trim(),
                          jourSemaine: jourSemaine,
                          heureDebut: fmtHeure(heureDebut!),
                          heureFin: fmtHeure(heureFin!),
                          zoneId: zoneId,
                        );
                  } else {
                    await ref.read(programmesRepositoryProvider).creerSpecial(
                          nom: nomController.text.trim(),
                          date: dateSpeciale!.toIso8601String().substring(0, 10),
                          heureDebut: fmtHeure(heureDebut!),
                          heureFin: fmtHeure(heureFin!),
                          zoneId: zoneId,
                        );
                  }
                  ref.invalidate(programmesProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (e) {
                  debugPrint('Erreur création programme: $e');
                  setState(() => erreur = "Impossible de créer ce programme. Vérifie que l'heure de fin est après l'heure de début.");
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
      decoration: BoxDecoration(color: couleur.shade50, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Icon(icon, size: 18, color: couleur.shade700),
          const SizedBox(height: 4),
          Text('$valeur', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: couleur.shade900)),
          Text(libelle, style: TextStyle(fontSize: 10, color: couleur.shade800)),
        ],
      ),
    );
  }
}

class _CarteProgramme extends StatelessWidget {
  const _CarteProgramme({required this.programme});

  final Programme programme;

  Future<void> _supprimer(BuildContext context, WidgetRef ref) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce programme ?'),
        content: Text('"${programme.nom}" sera définitivement supprimé.'),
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
      await ref.read(programmesRepositoryProvider).desactiver(programme.id);
      ref.invalidate(programmesProvider);
    } catch (e) {
      debugPrint('Erreur suppression programme: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suppression impossible. Réessaie.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final estFixe = programme.type == 'fixe';
    final couleur = estFixe ? Colors.cyan : Colors.deepPurple;
    final sousTitre = estFixe
        ? '${libelleJour(programme.jourSemaine ?? 0)} · ${programme.heureDebut} - ${programme.heureFin}'
        : '${programme.date} · ${programme.heureDebut} - ${programme.heureFin}';

    return Consumer(
      builder: (context, ref, _) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: couleur.shade50, borderRadius: BorderRadius.circular(10)),
              child: Icon(
                estFixe ? Icons.repeat : Icons.event,
                size: 18,
                color: couleur.shade700,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(programme.nom, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 11, color: Theme.of(context).colorScheme.outline),
                        const SizedBox(width: 3),
                        Text(sousTitre, style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ],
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