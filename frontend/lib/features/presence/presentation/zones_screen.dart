import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../data/zone_geofence.dart';
import '../domain/presence_providers.dart';

class ZonesScreen extends ConsumerWidget {
  const ZonesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zones = ref.watch(zonesActivesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Zones de pointage')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(zonesActivesProvider),
        child: zones.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Erreur : $err')),
          data: (liste) {
            if (liste.isEmpty) {
              return const Center(child: Text('Aucune zone configurée.'));
            }
            return ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                  decoration: BoxDecoration(
                      color: Colors.brown.shade50,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_on_outlined,
                          size: 18, color: Colors.brown.shade700),
                      const SizedBox(width: 6),
                      Text('${liste.length} zone(s) surveillée(s)',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.brown.shade900)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ...liste.map((z) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _CarteZone(zone: z),
                    )),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () =>
            _ouvrirFormulaireZone(context, ref, zoneExistante: null),
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle zone'),
      ),
    );
  }
}

Future<void> _ouvrirFormulaireZone(
  BuildContext context,
  WidgetRef ref, {
  required ZoneGeofence? zoneExistante,
}) async {
  final nomController = TextEditingController(text: zoneExistante?.nom ?? '');
  final latController =
      TextEditingController(text: zoneExistante?.latitude.toString() ?? '');
  final lonController =
      TextEditingController(text: zoneExistante?.longitude.toString() ?? '');
  final rayonController = TextEditingController(
      text: (zoneExistante?.rayonMetres ?? 100).toString());
  String? erreur;
  bool recuperationPosition = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title:
            Text(zoneExistante == null ? 'Nouvelle zone' : 'Modifier la zone'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (zoneExistante == null) ...[
                TextField(
                  controller: nomController,
                  decoration: const InputDecoration(labelText: 'Nom du lieu'),
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: latController,
                      decoration: const InputDecoration(labelText: 'Latitude'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: lonController,
                      decoration: const InputDecoration(labelText: 'Longitude'),
                      keyboardType: const TextInputType.numberWithOptions(
                          decimal: true, signed: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: recuperationPosition
                      ? null
                      : () async {
                          setState(() => recuperationPosition = true);
                          try {
                            var permission = await Geolocator.checkPermission();
                            if (permission == LocationPermission.denied) {
                              permission = await Geolocator.requestPermission();
                            }
                            if (permission == LocationPermission.denied ||
                                permission ==
                                    LocationPermission.deniedForever) {
                              if (dialogContext.mounted) {
                                final ouvrir = await showDialog<bool>(
                                  context: dialogContext,
                                  builder: (ctx) => AlertDialog(
                                    title:
                                        const Text('Localisation désactivée'),
                                    content: const Text(
                                      "L'accès à ta position est nécessaire pour remplir les coordonnées automatiquement. Active-le dans les réglages de l'application.",
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        child: const Text('Annuler'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        child:
                                            const Text('Ouvrir les réglages'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ouvrir == true)
                                  await Geolocator.openAppSettings();
                              }
                              return;
                            }

                            final serviceActif =
                                await Geolocator.isLocationServiceEnabled();
                            if (!serviceActif) {
                              if (dialogContext.mounted) {
                                final ouvrir = await showDialog<bool>(
                                  context: dialogContext,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('GPS désactivé'),
                                    content: const Text(
                                      'Le service de localisation du téléphone est désactivé. Active-le dans les réglages.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(false),
                                        child: const Text('Annuler'),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.of(ctx).pop(true),
                                        child:
                                            const Text('Ouvrir les réglages'),
                                      ),
                                    ],
                                  ),
                                );
                                if (ouvrir == true)
                                  await Geolocator.openLocationSettings();
                              }
                              return;
                            }

                            final position =
                                await Geolocator.getCurrentPosition();
                            latController.text = position.latitude.toString();
                            lonController.text = position.longitude.toString();
                          } catch (e) {
                            debugPrint('Erreur récupération position: $e');
                            setState(() => erreur =
                                'Impossible de récupérer ta position actuelle.');
                          } finally {
                            setState(() => recuperationPosition = false);
                          }
                        },
                  icon: recuperationPosition
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.my_location, size: 16),
                  label: const Text('Utiliser ma position actuelle'),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: rayonController,
                decoration: const InputDecoration(labelText: 'Rayon (mètres)'),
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
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              final lat = double.tryParse(latController.text.trim());
              final lon = double.tryParse(lonController.text.trim());
              final rayon = int.tryParse(rayonController.text.trim());

              if (lat == null || lon == null) {
                setState(() => erreur =
                    'Latitude et longitude doivent être des nombres valides.');
                return;
              }
              if (rayon == null || rayon < 10) {
                setState(() => erreur =
                    'Le rayon doit être un nombre entier d\'au moins 10 mètres.');
                return;
              }
              if (zoneExistante == null && nomController.text.trim().isEmpty) {
                setState(() => erreur = 'Le nom est requis.');
                return;
              }

              try {
                if (zoneExistante == null) {
                  await ref.read(presenceRepositoryProvider).creerZone(
                        nom: nomController.text.trim(),
                        latitude: lat,
                        longitude: lon,
                        rayonMetres: rayon,
                      );
                } else {
                  await ref.read(presenceRepositoryProvider).modifierZone(
                        zoneExistante.id,
                        latitude: lat,
                        longitude: lon,
                        rayonMetres: rayon,
                      );
                }
                ref.invalidate(zonesActivesProvider);
                if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              } catch (e) {
                debugPrint('Erreur enregistrement zone: $e');
                setState(() => erreur = "Impossible d'enregistrer cette zone.");
              }
            },
            child: Text(zoneExistante == null ? 'Créer' : 'Enregistrer'),
          ),
        ],
      ),
    ),
  );
}

class _CarteZone extends StatelessWidget {
  const _CarteZone({required this.zone});

  final ZoneGeofence zone;

  Future<void> _desactiver(BuildContext context, WidgetRef ref) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer cette zone ?'),
        content: Text(
          '"${zone.nom}" ne sera plus surveillée et disparaîtra de cette liste. '
          "L'historique des pointages déjà effectués dans cette zone est conservé.",
        ),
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
          .read(presenceRepositoryProvider)
          .modifierZone(zone.id, actif: false);
      ref.invalidate(zonesActivesProvider);
    } catch (e) {
      debugPrint('Erreur désactivation zone: $e');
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
        decoration: BoxDecoration(
          border:
              Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () =>
                    _ouvrirFormulaireZone(context, ref, zoneExistante: zone),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                            color: Colors.brown.shade50,
                            borderRadius: BorderRadius.circular(10)),
                        child: Icon(Icons.location_on_outlined,
                            size: 18, color: Colors.brown.shade700),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(zone.nom,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 13)),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Icon(Icons.my_location,
                                    size: 11,
                                    color:
                                        Theme.of(context).colorScheme.outline),
                                const SizedBox(width: 3),
                                Expanded(
                                  child: Text(
                                    '${zone.latitude.toStringAsFixed(6)}, ${zone.longitude.toStringAsFixed(6)}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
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
                        child: Text('${zone.rayonMetres} m',
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, size: 20),
              onPressed: () => _desactiver(context, ref),
              tooltip: 'Supprimer',
            ),
          ],
        ),
      ),
    );
  }
}
