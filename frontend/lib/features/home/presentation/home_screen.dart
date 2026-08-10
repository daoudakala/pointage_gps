import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/date_fr.dart';
import '../../auth/domain/auth_provider.dart';
import '../../presence/data/presence.dart';
import '../../presence/domain/presence_providers.dart';
import '../../presence/presentation/manual_confirm_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _geofencingDemarre = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _demarrerGeofencingSiServiteur());
  }

  Future<void> _demarrerGeofencingSiServiteur() async {
    if (_geofencingDemarre) return;
    final session = ref.read(authProvider);
    debugPrint(
        'HomeScreen: rôle=${session.role}, estServiteur=${session.estServiteur}');
    if (!session.estServiteur) return;

    final permissionOk =
        await ref.read(geofenceServiceProvider).permissionArrierePlanAccordee();
    debugPrint('HomeScreen: permission arrière-plan accordée=$permissionOk');
    if (!permissionOk) return;

    try {
      final zones = await ref.read(zonesActivesProvider.future);
      debugPrint(
          'HomeScreen: ${zones.length} zone(s) récupérée(s) depuis le serveur');
      if (zones.isNotEmpty) {
        ref.read(geofenceServiceProvider).demarrer(zones);
        ref.read(syncServiceProvider).demarrer();
        _geofencingDemarre = true;
      }
    } catch (e) {
      debugPrint('HomeScreen: erreur récupération zones: $e');
    }
  }

  Future<void> _ouvrirConfirmationManuelle() async {
    final zonesAsync = ref.read(zonesActivesProvider);
    final zones = zonesAsync.valueOrNull;
    if (zones == null || zones.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune zone configurée pour le moment.')),
      );
      return;
    }

    final confirme = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ManualConfirmSheet(zoneId: zones.first.id),
    );

    if (confirme == true) {
      ref.invalidate(presenceDuJourProvider);
      ref.invalidate(historiqueProvider);
      ref.invalidate(presenceLocaleNonSyncDuJourProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider);
    final presenceDuJour = ref.watch(presenceDuJourProvider);
    final presenceLocaleNonSync =
        ref.watch(presenceLocaleNonSyncDuJourProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accueil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.lock_reset_outlined),
            tooltip: 'Changer mon mot de passe',
            onPressed: () => context.push('/changer-mot-de-passe'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Se déconnecter',
            onPressed: () async {
              await ref.read(authProvider.notifier).deconnecter();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(syncServiceProvider).synchroniser();
          ref.invalidate(presenceDuJourProvider);
          ref.invalidate(presenceLocaleNonSyncDuJourProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
          children: [
            Text(formatDateFr(DateTime.now()),
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('Shalom', style: Theme.of(context).textTheme.titleLarge),
                if (!session.estServiteur) _BadgeRole(role: session.role),
              ],
            ),
            const SizedBox(height: 20),
            if (session.estServiteur) ...[
              presenceDuJour.when(
                loading: () => const _CarteStatutChargement(),
                error: (err, _) => _CarteStatutErreur(message: '$err'),
                data: (presence) {
                  if (presence != null) {
                    return _CarteStatutDuJour(presence: presence);
                  }
                  return presenceLocaleNonSync.when(
                    loading: () => const _CarteStatutChargement(),
                    error: (_, __) => const _CarteStatutAucunPointage(),
                    data: (enAttenteLocal) => enAttenteLocal
                        ? const _CarteStatutEnAttenteSync()
                        : const _CarteStatutAucunPointage(),
                  );
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _ouvrirConfirmationManuelle,
                icon: const Icon(Icons.touch_app_outlined),
                label: const Text('Confirmer manuellement ma présence'),
              ),
              const SizedBox(height: 20),
              _TuileMenu(
                icon: Icons.history,
                couleur: Colors.teal,
                titre: 'Historique',
                onTap: () => context.push('/history'),
              ),
              const SizedBox(height: 8),
              _TuileMenu(
                icon: Icons.assignment_outlined,
                couleur: Colors.indigo,
                titre: 'Mes demandes',
                sousTitre: 'Absences et permissions',
                onTap: () => context.push('/demandes'),
              ),
              const SizedBox(height: 8),
              _TuileMenu(
                icon: Icons.notifications_outlined,
                couleur: Colors.amber,
                titre: 'Notifications',
                onTap: () => context.push('/notifications'),
              ),
            ] else ...[
              _TuileMenu(
                icon: Icons.bar_chart_outlined,
                couleur: Colors.purple,
                titre: 'Tableau de bord',
                sousTitre: 'Statistiques, recherche, export',
                onTap: () => context.push('/dashboard'),
              ),
              const SizedBox(height: 8),
              _TuileMenu(
                icon: Icons.groups_2_outlined,
                couleur: Colors.green,
                titre: 'Présences du jour',
                sousTitre: 'Par département, en temps réel',
                onTap: () => context.push('/roster'),
              ),
              const SizedBox(height: 8),
              _TuileMenu(
                icon: Icons.leaderboard_outlined,
                couleur: Colors.deepOrange,
                titre: 'Mes serviteurs',
                sousTitre: 'Présences, retards, absences par personne',
                onTap: () => context.push('/serviteurs-stats'),
              ),
              if (session.role != 'pasteur') ...[
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.event_note_outlined,
                  couleur: Colors.cyan,
                  titre: 'Programmes',
                  sousTitre: 'Cultes fixes et programmes spéciaux',
                  onTap: () => context.push('/programmes'),
                ),
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.how_to_reg_outlined,
                  couleur: Colors.lightGreen,
                  titre: 'Pointer un serviteur',
                  sousTitre: 'Pour ceux sans smartphone',
                  onTap: () => context.push('/saisie-manuelle'),
                ),
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.fact_check_outlined,
                  couleur: Colors.orange,
                  titre: 'Demandes à traiter',
                  sousTitre: 'Absences et permissions en attente',
                  onTap: () => context.push('/validation'),
                ),
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.history_outlined,
                  couleur: Colors.blueGrey,
                  titre: 'Demandes traitées',
                  sousTitre: 'Validées et refusées',
                  onTap: () => context.push('/demandes-traitees'),
                ),
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.people_outline,
                  couleur: Colors.pink,
                  titre: 'Utilisateurs',
                  sousTitre: 'Validation des comptes, affectation',
                  onTap: () => context.push('/utilisateurs'),
                ),
              ],
              if (session.role == 'admin') ...[
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.location_on_outlined,
                  couleur: Colors.brown,
                  titre: 'Zones de pointage',
                  sousTitre: 'Lieux GPS surveillés',
                  onTap: () => context.push('/zones'),
                ),
                const SizedBox(height: 8),
                _TuileMenu(
                  icon: Icons.corporate_fare_outlined,
                  couleur: Colors.deepPurple,
                  titre: 'Organisation',
                  sousTitre: 'Départements et équipes',
                  onTap: () => context.push('/organisation'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TuileMenu extends StatelessWidget {
  const _TuileMenu({
    required this.icon,
    required this.couleur,
    required this.titre,
    required this.onTap,
    this.sousTitre,
  });

  final IconData icon;
  final MaterialColor couleur;
  final String titre;
  final String? sousTitre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: couleur.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: couleur.shade700, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titre,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    if (sousTitre != null) ...[
                      const SizedBox(height: 2),
                      Text(sousTitre!,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  size: 20, color: Theme.of(context).colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeRole extends StatelessWidget {
  const _BadgeRole({required this.role});

  final String? role;

  (String, IconData, MaterialColor) get _infos {
    switch (role) {
      case 'admin':
        return ('Administrateur', Icons.shield_outlined, Colors.purple);
      case 'responsable':
        return ('Responsable', Icons.supervisor_account_outlined, Colors.blue);
      case 'pasteur':
        return ('Pasteur', Icons.stars_outlined, Colors.teal);
      default:
        return ('Inconnu', Icons.help_outline, Colors.grey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (libelle, icon, couleur) = _infos;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: couleur.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: couleur.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: couleur.shade700),
          const SizedBox(width: 5),
          Text(
            libelle,
            style: TextStyle(
                color: couleur.shade900,
                fontWeight: FontWeight.w600,
                fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CarteStatutDuJour extends StatelessWidget {
  const _CarteStatutDuJour({required this.presence});

  final Presence presence;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green.shade800),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Présence enregistrée',
                    style: TextStyle(
                        color: Colors.green.shade900,
                        fontWeight: FontWeight.w500)),
                Text(
                  'Aujourd\'hui à ${formatHeure(presence.heureArrivee)}',
                  style: TextStyle(color: Colors.green.shade900, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteStatutAucunPointage extends StatelessWidget {
  const _CarteStatutAucunPointage();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          const Expanded(child: Text("En attente de votre arrivée")),
        ],
      ),
    );
  }
}

class _CarteStatutEnAttenteSync extends StatelessWidget {
  const _CarteStatutEnAttenteSync();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_sync_outlined, color: Colors.blue.shade800),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Présence enregistrée localement',
                    style: TextStyle(
                        color: Colors.blue.shade900,
                        fontWeight: FontWeight.w500)),
                Text(
                  'En attente de connexion pour synchroniser',
                  style: TextStyle(color: Colors.blue.shade900, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteStatutChargement extends StatelessWidget {
  const _CarteStatutChargement();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
        height: 56, child: Center(child: CircularProgressIndicator()));
  }
}

class _CarteStatutErreur extends StatelessWidget {
  const _CarteStatutErreur({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text('Impossible de charger le statut du jour : $message');
  }
}
