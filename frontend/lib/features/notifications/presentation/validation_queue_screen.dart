import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/absence.dart';
import '../data/demande_permission.dart';
import '../data/libelles.dart';
import '../domain/notifications_providers.dart';

class ValidationQueueScreen extends ConsumerWidget {
  const ValidationQueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final absences = ref.watch(absencesEnAttenteProvider);
    final permissions = ref.watch(permissionsEnAttenteProvider);

    final nbPermissions = permissions.valueOrNull?.length ?? 0;
    final nbAbsences = absences.valueOrNull?.length ?? 0;
    final chargementInitial = permissions.isLoading || absences.isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Demandes à traiter')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(absencesEnAttenteProvider);
          ref.invalidate(permissionsEnAttenteProvider);
        },
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
          children: [
            if (!chargementInitial)
              Row(
                children: [
                  Expanded(
                    child: _PastilleResume(
                      valeur: nbPermissions,
                      libelle: 'Permissions',
                      couleur: Colors.indigo,
                      icon: Icons.assignment_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PastilleResume(
                      valeur: nbAbsences,
                      libelle: 'Absences',
                      couleur: Colors.amber,
                      icon: Icons.event_busy_outlined,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),
            permissions.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (err, _) => Text('Erreur permissions : $err'),
              data: (liste) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (liste.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.assignment_outlined,
                            size: 16, color: Colors.indigo.shade700),
                        const SizedBox(width: 6),
                        Text('Permissions',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...liste.map((p) => _CartePermission(demande: p)),
                    const SizedBox(height: 16),
                  ],
                ],
              ),
            ),
            absences.when(
              loading: () => const SizedBox.shrink(),
              error: (err, _) => Text('Erreur absences : $err'),
              data: (liste) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (liste.isNotEmpty) ...[
                    Row(
                      children: [
                        Icon(Icons.event_busy_outlined,
                            size: 16, color: Colors.amber.shade700),
                        const SizedBox(width: 6),
                        Text('Absences',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...liste.map((a) => _CarteAbsence(demande: a)),
                  ],
                ],
              ),
            ),
            if ((permissions.valueOrNull?.isEmpty ?? false) &&
                (absences.valueOrNull?.isEmpty ?? false))
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: Text('Aucune demande en attente.')),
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

class _CartePermission extends ConsumerStatefulWidget {
  const _CartePermission({required this.demande});

  final DemandePermission demande;

  @override
  ConsumerState<_CartePermission> createState() => _CartePermissionState();
}

class _CartePermissionState extends ConsumerState<_CartePermission> {
  bool _chargement = false;

  Future<void> _traiter(bool valider) async {
    setState(() => _chargement = true);
    try {
      await ref.read(notificationsRepositoryProvider).traiterPermission(
            widget.demande.id,
            valider: valider,
            commentaireResponsable:
                valider ? null : 'Refusée depuis la file de validation',
          );
      ref.invalidate(permissionsEnAttenteProvider);
    } catch (e) {
      debugPrint('Erreur traitement permission: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Impossible de traiter cette demande. Réessayez.')),
        );
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _CarteAction(
      nomUtilisateur: widget.demande.nom ?? 'Utilisateur inconnu',
      titre:
          'Permission · ${widget.demande.dateDebut} au ${widget.demande.dateFin}',
      sousTitre: libelleType(widget.demande.type),
      motif: widget.demande.motif,
      couleur: Colors.indigo,
      chargement: _chargement,
      onValider: () => _traiter(true),
      onRefuser: () => _traiter(false),
    );
  }
}

class _CarteAbsence extends ConsumerStatefulWidget {
  const _CarteAbsence({required this.demande});

  final Absence demande;

  @override
  ConsumerState<_CarteAbsence> createState() => _CarteAbsenceState();
}

class _CarteAbsenceState extends ConsumerState<_CarteAbsence> {
  bool _chargement = false;

  Future<void> _traiter(bool valider) async {
    setState(() => _chargement = true);
    try {
      await ref
          .read(notificationsRepositoryProvider)
          .traiterAbsence(widget.demande.id, valider: valider);
      ref.invalidate(absencesEnAttenteProvider);
    } catch (e) {
      debugPrint('Erreur traitement absence: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Impossible de traiter cette demande. Réessayez.')),
        );
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _CarteAction(
      nomUtilisateur: widget.demande.nom ?? 'Utilisateur inconnu',
      titre:
          'Absence · ${widget.demande.dateDebut} au ${widget.demande.dateFin}',
      sousTitre: libelleType(widget.demande.type),
      motif: widget.demande.motif,
      couleur: Colors.amber,
      chargement: _chargement,
      onValider: () => _traiter(true),
      onRefuser: () => _traiter(false),
    );
  }
}

class _CarteAction extends StatelessWidget {
  const _CarteAction({
    required this.nomUtilisateur,
    required this.titre,
    required this.sousTitre,
    required this.couleur,
    required this.chargement,
    required this.onValider,
    required this.onRefuser,
    this.motif,
  });

  final String nomUtilisateur;
  final String titre;
  final String sousTitre;
  final MaterialColor couleur;
  final bool chargement;
  final VoidCallback onValider;
  final VoidCallback onRefuser;
  final String? motif;

  @override
  Widget build(BuildContext context) {
    final initiale =
        nomUtilisateur.isNotEmpty ? nomUtilisateur[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: couleur.shade100),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: couleur.shade50,
                child: Text(initiale,
                    style: TextStyle(
                        color: couleur.shade800,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nomUtilisateur,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(titre, style: Theme.of(context).textTheme.bodySmall),
                    Text(sousTitre,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          if (motif != null && motif!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '« ${motif!.trim()} »',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: chargement ? null : onValider,
                  icon: chargement
                      ? const SizedBox(
                          height: 14,
                          width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.check, size: 16),
                  label: const Text('Valider'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: chargement ? null : onRefuser,
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Refuser'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
