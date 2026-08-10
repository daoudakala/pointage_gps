import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/domain/auth_provider.dart';
import '../data/app_user.dart';
import '../data/congregation.dart';
import '../data/departement.dart';
import '../data/equipe.dart';
import '../domain/organisation_providers.dart';

(MaterialColor, IconData) _infosRole(String role) {
  switch (role) {
    case 'admin':
      return (Colors.purple, Icons.shield_outlined);
    case 'responsable':
      return (Colors.blue, Icons.supervisor_account_outlined);
    case 'pasteur':
      return (Colors.teal, Icons.stars_outlined);
    default:
      return (Colors.blueGrey, Icons.person_outline);
  }
}

class UtilisateursScreen extends ConsumerWidget {
  const UtilisateursScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateurs = ref.watch(utilisateursProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Utilisateurs')),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(utilisateursProvider),
        child: utilisateurs.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Erreur : $err')),
          data: (liste) {
            if (liste.isEmpty) {
              return const Center(child: Text('Aucun utilisateur.'));
            }

            final enAttente = liste.where((u) => u.enAttenteValidation).length;
            final actifs = liste.length - enAttente;

            return ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 16, 16, 96 + MediaQuery.of(context).padding.bottom),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _PastilleResume(
                        valeur: actifs,
                        libelle: 'Actifs',
                        couleur: Colors.green,
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _PastilleResume(
                        valeur: enAttente,
                        libelle: 'En attente',
                        couleur: Colors.amber,
                        icon: Icons.hourglass_empty,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...liste.map((u) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _CarteUtilisateur(utilisateur: u),
                    )),
              ],
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ouvrirFormulaireSansTelephone(context, ref),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Sans smartphone'),
      ),
    );
  }

  Future<void> _ouvrirFormulaireSansTelephone(
      BuildContext context, WidgetRef ref) async {
    List<Departement> departements;
    List<Congregation> congregations;
    try {
      final resultats = await Future.wait([
        ref.read(departementsProvider.future),
        ref.read(congregationsProvider.future),
      ]);
      departements = resultats[0] as List<Departement>;
      congregations = resultats[1] as List<Congregation>;
    } catch (e) {
      debugPrint('Erreur chargement listes (création sans téléphone): $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Impossible de charger les listes. Réessaie.')),
        );
      }
      return;
    }

    if (departements.isEmpty || congregations.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Crée d\'abord un département et une congrégation.')),
        );
      }
      return;
    }

    final nomController = TextEditingController();
    final telephoneController = TextEditingController();
    String departementId = departements.first.id;
    String congregationId = congregations.first.id;
    String? erreur;

    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Serviteur sans smartphone'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomController,
                  decoration: const InputDecoration(labelText: 'Nom complet'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: telephoneController,
                  decoration:
                      const InputDecoration(labelText: 'Téléphone (optionnel)'),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: departementId,
                  decoration: const InputDecoration(labelText: 'Département'),
                  items: departements
                      .map((d) =>
                          DropdownMenuItem(value: d.id, child: Text(d.nom)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => departementId = v ?? departementId),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: congregationId,
                  decoration: const InputDecoration(labelText: 'Congrégation'),
                  items: congregations
                      .map((c) =>
                          DropdownMenuItem(value: c.id, child: Text(c.nom)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => congregationId = v ?? congregationId),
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
                if (nomController.text.trim().isEmpty) {
                  setState(() => erreur = 'Le nom est requis.');
                  return;
                }
                try {
                  await ref
                      .read(organisationRepositoryProvider)
                      .creerSansTelephone(
                        nom: nomController.text.trim(),
                        departementId: departementId,
                        congregationId: congregationId,
                        telephone: telephoneController.text.trim().isEmpty
                            ? null
                            : telephoneController.text.trim(),
                      );
                  ref.invalidate(utilisateursProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (e) {
                  debugPrint('Erreur création sans téléphone: $e');
                  setState(() => erreur = 'Impossible de créer ce compte.');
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

class _CarteUtilisateur extends ConsumerStatefulWidget {
  const _CarteUtilisateur({required this.utilisateur});

  final AppUser utilisateur;

  @override
  ConsumerState<_CarteUtilisateur> createState() => _CarteUtilisateurState();
}

class _CarteUtilisateurState extends ConsumerState<_CarteUtilisateur> {
  bool _chargement = false;

  Future<void> _valider() async {
    setState(() => _chargement = true);
    try {
      await ref
          .read(organisationRepositoryProvider)
          .validerCompte(widget.utilisateur.id);
      ref.invalidate(utilisateursProvider);
    } catch (e) {
      debugPrint('Erreur validation compte: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Impossible de valider ce compte.')),
        );
      }
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _ouvrirAffectation() async {
    List<Departement> departements;
    try {
      departements = await ref.read(departementsProvider.future);
    } catch (e) {
      debugPrint('Erreur chargement départements (affectation): $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Impossible de charger les départements. Réessaie.')),
        );
      }
      return;
    }

    if (departements.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Crée d\'abord un département dans "Organisation".')),
        );
      }
      return;
    }

    String? departementSelectionne =
        widget.utilisateur.departementId ?? departements.first.id;
    List<Equipe> equipesDisponibles;
    try {
      equipesDisponibles = await ref
          .read(organisationRepositoryProvider)
          .equipes(departementId: departementSelectionne);
    } catch (e) {
      debugPrint('Erreur chargement équipes (affectation): $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Impossible de charger les équipes. Réessaie.')),
        );
      }
      return;
    }

    String? equipeSelectionnee =
        equipesDisponibles.any((e) => e.id == widget.utilisateur.equipeId)
            ? widget.utilisateur.equipeId
            : null;

    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Affecter ${widget.utilisateur.nom}',
                  style: Theme.of(sheetContext).textTheme.titleMedium),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: departementSelectionne,
                decoration: const InputDecoration(labelText: 'Département'),
                items: departements
                    .map((d) =>
                        DropdownMenuItem(value: d.id, child: Text(d.nom)))
                    .toList(),
                onChanged: (v) async {
                  final nouvellesEquipes = await ref
                      .read(organisationRepositoryProvider)
                      .equipes(departementId: v);
                  setSheetState(() {
                    departementSelectionne = v;
                    equipesDisponibles = nouvellesEquipes;
                    equipeSelectionnee = null;
                  });
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: equipeSelectionnee,
                decoration:
                    const InputDecoration(labelText: 'Équipe (optionnel)'),
                items: equipesDisponibles
                    .map((e) =>
                        DropdownMenuItem(value: e.id, child: Text(e.nom)))
                    .toList(),
                onChanged: (v) => setSheetState(() => equipeSelectionnee = v),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () async {
                  try {
                    await ref
                        .read(organisationRepositoryProvider)
                        .affecterUtilisateur(
                          widget.utilisateur.id,
                          departementId: departementSelectionne,
                          equipeId: equipeSelectionnee,
                        );
                    ref.invalidate(utilisateursProvider);
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text(
                                '${widget.utilisateur.nom} affecté(e) avec succès.')),
                      );
                    }
                  } catch (e) {
                    debugPrint('Erreur affectation: $e');
                    if (sheetContext.mounted) {
                      ScaffoldMessenger.of(sheetContext).showSnackBar(
                        const SnackBar(
                            content:
                                Text("Impossible d'affecter cet utilisateur.")),
                      );
                    }
                  }
                },
                child: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _ouvrirChangementRole() async {
    const roles = ['serviteur', 'responsable', 'pasteur', 'admin'];
    String roleSelectionne = widget.utilisateur.role;
    String? erreur;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: Text('Changer le rôle de ${widget.utilisateur.nom}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: roleSelectionne,
                decoration: const InputDecoration(labelText: 'Rôle'),
                items: roles
                    .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => roleSelectionne = v ?? roleSelectionne),
              ),
              if (roleSelectionne == 'pasteur') ...[
                const SizedBox(height: 8),
                const Text(
                  'Le pasteur voit tous les rapports de toute l\'église, sans droit de gestion des comptes ou départements.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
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
                try {
                  await ref
                      .read(organisationRepositoryProvider)
                      .changerRole(widget.utilisateur.id, roleSelectionne);
                  ref.invalidate(utilisateursProvider);
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (e) {
                  debugPrint('Erreur changement de rôle: $e');
                  setState(() => erreur = 'Impossible de changer le rôle.');
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _reinitialiserMotDePasse() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Réinitialiser le mot de passe ?'),
        content: Text(
          'Un nouveau mot de passe temporaire sera généré pour "${widget.utilisateur.nom}". '
          'Tu devras le lui communiquer toi-même — il ne sera plus jamais affiché ensuite.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      final motDePasse = await ref
          .read(organisationRepositoryProvider)
          .reinitialiserMotDePasse(widget.utilisateur.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Mot de passe temporaire'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  'Communique ce mot de passe à ${widget.utilisateur.nom} — il ne sera plus réaffiché.'),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(dialogContext).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  motDePasse,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      fontFamily: 'monospace'),
                ),
              ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Fermer'),
            ),
          ],
        ),
      );
    } catch (e) {
      debugPrint('Erreur réinitialisation mot de passe: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Impossible de réinitialiser le mot de passe.')),
        );
      }
    }
  }

  Future<void> _supprimer() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Supprimer ce compte ?'),
        content: Text(
          '"${widget.utilisateur.nom}" ne pourra plus se connecter. Son historique de présences/absences est conservé.',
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
          .read(organisationRepositoryProvider)
          .supprimerUtilisateur(widget.utilisateur.id);
      ref.invalidate(utilisateursProvider);
    } catch (e) {
      debugPrint('Erreur suppression utilisateur: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Suppression impossible.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.utilisateur;
    final session = ref.watch(authProvider);
    final estAdmin = session.role == 'admin';
    final peutSupprimer =
        estAdmin || (session.role == 'responsable' && u.role == 'serviteur');
    final departements = ref.watch(departementsProvider).valueOrNull ?? [];
    final equipes = ref.watch(equipesProvider).valueOrNull ?? [];
    final (couleurRole, iconeRole) = _infosRole(u.role);
    final initiale = u.nom.isNotEmpty ? u.nom[0].toUpperCase() : '?';

    String? nomDepartement;
    String? nomEquipe;
    if (u.departementId != null) {
      final match = departements.where((d) => d.id == u.departementId);
      nomDepartement = match.isNotEmpty ? match.first.nom : null;
    }
    if (u.equipeId != null) {
      final match = equipes.where((e) => e.id == u.equipeId);
      nomEquipe = match.isNotEmpty ? match.first.nom : null;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(
          color: u.enAttenteValidation
              ? Colors.amber.shade200
              : Theme.of(context).colorScheme.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(12),
        color: u.enAttenteValidation
            ? Colors.amber.shade50.withOpacity(0.3)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: u.enAttenteValidation
                    ? Colors.amber.shade100
                    : couleurRole.shade50,
                child: Text(
                  initiale,
                  style: TextStyle(
                    color: u.enAttenteValidation
                        ? Colors.amber.shade900
                        : couleurRole.shade800,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(u.nom,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                    Text(u.telephone ?? u.email ?? '',
                        style: Theme.of(context).textTheme.bodySmall),
                    if (nomDepartement != null) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.corporate_fare_outlined,
                              size: 12,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 4),
                          Text(
                            nomEquipe != null
                                ? '$nomDepartement · $nomEquipe'
                                : nomDepartement,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                    color:
                                        Theme.of(context).colorScheme.primary),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: u.enAttenteValidation
                          ? Colors.amber.shade100
                          : couleurRole.shade50,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          u.enAttenteValidation
                              ? Icons.hourglass_empty
                              : iconeRole,
                          size: 12,
                          color: u.enAttenteValidation
                              ? Colors.amber.shade900
                              : couleurRole.shade800,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          u.role,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: u.enAttenteValidation
                                ? Colors.amber.shade900
                                : couleurRole.shade800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (estAdmin)
                    IconButton(
                      icon: const Icon(Icons.admin_panel_settings_outlined,
                          size: 18),
                      tooltip: 'Changer le rôle',
                      onPressed: _ouvrirChangementRole,
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (u.enAttenteValidation)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _chargement ? null : _valider,
                    icon: _chargement
                        ? const SizedBox(
                            height: 14,
                            width: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check, size: 16),
                    label: const Text('Valider le compte'),
                  ),
                )
              else
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _ouvrirAffectation,
                    icon: const Icon(Icons.group_add_outlined, size: 16),
                    label: const Text('Affecter équipe'),
                  ),
                ),
              if (peutSupprimer) ...[
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.lock_reset_outlined, size: 20),
                  tooltip: 'Réinitialiser le mot de passe',
                  onPressed: _reinitialiserMotDePasse,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: 'Supprimer',
                  onPressed: _supprimer,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
