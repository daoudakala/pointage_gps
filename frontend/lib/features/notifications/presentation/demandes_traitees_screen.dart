import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/absence.dart';
import '../data/demande_permission.dart';
import '../data/libelles.dart';
import '../domain/notifications_providers.dart';

enum _Filtre { toutes, validees, refusees }

class DemandesTraiteesScreen extends ConsumerStatefulWidget {
  const DemandesTraiteesScreen({super.key});

  @override
  ConsumerState<DemandesTraiteesScreen> createState() => _DemandesTraiteesScreenState();
}

class _DemandesTraiteesScreenState extends ConsumerState<DemandesTraiteesScreen> {
  _Filtre _filtre = _Filtre.toutes;
  bool _chargement = true;
  String? _erreur;
  List<Absence> _absences = [];
  List<DemandePermission> _permissions = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  String? get _statutParam {
    switch (_filtre) {
      case _Filtre.validees:
        return 'validee';
      case _Filtre.refusees:
        return 'refusee';
      case _Filtre.toutes:
        return null;
    }
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final repository = ref.read(notificationsRepositoryProvider);
      final resultats = await Future.wait([
        repository.absencesTraitees(statut: _statutParam),
        repository.permissionsTraitees(statut: _statutParam),
      ]);
      if (!mounted) return;
      setState(() {
        _absences = resultats[0] as List<Absence>;
        _permissions = resultats[1] as List<DemandePermission>;
      });
    } catch (e) {
      debugPrint('Erreur chargement demandes traitées: $e');
      if (mounted) setState(() => _erreur = 'Impossible de charger l\'historique.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _absences.length + _permissions.length;
    final validees = [..._absences.where((a) => a.statut == 'validee'), ..._permissions.where((p) => p.statut == 'validee')].length;
    final refusees = total - validees;

    return Scaffold(
      appBar: AppBar(title: const Text('Demandes traitées')),
      body: Column(
        children: [
          if (!_chargement && _erreur == null && total > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _PastilleResume(
                      valeur: validees,
                      libelle: 'Validées',
                      couleur: Colors.green,
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PastilleResume(
                      valeur: refusees,
                      libelle: 'Refusées',
                      couleur: Colors.red,
                      icon: Icons.cancel_outlined,
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: _filtre == _Filtre.toutes,
                  onSelected: (_) {
                    setState(() => _filtre = _Filtre.toutes);
                    _charger();
                  },
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Validées'),
                  selected: _filtre == _Filtre.validees,
                  onSelected: (_) {
                    setState(() => _filtre = _Filtre.validees);
                    _charger();
                  },
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.cancel_outlined, size: 16),
                  label: const Text('Refusées'),
                  selected: _filtre == _Filtre.refusees,
                  onSelected: (_) {
                    setState(() => _filtre = _Filtre.refusees);
                    _charger();
                  },
                ),
              ],
            ),
          ),
          if (_chargement)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_erreur != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            )
          else if (total == 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('Aucune demande traitée pour le moment.')),
            )
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _charger,
                child: ListView(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
                  children: [
                    if (_permissions.isNotEmpty) ...[
                      Row(
                        children: [
                          Icon(Icons.assignment_outlined, size: 16, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 6),
                          Text('Permissions',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ..._permissions.map((p) => _CarteTraitee(
                            nom: p.nom ?? 'Utilisateur inconnu',
                            titre: 'Permission · ${p.dateDebut} au ${p.dateFin}',
                            sousTitre: libelleType(p.type),
                            motif: p.motif,
                            statut: p.statut,
                          )),
                      const SizedBox(height: 16),
                    ],
                    if (_absences.isNotEmpty) ...[
                      Row(
                        children: [
                          Icon(Icons.event_busy_outlined, size: 16, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 6),
                          Text('Absences',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ..._absences.map((a) => _CarteTraitee(
                            nom: a.nom ?? 'Utilisateur inconnu',
                            titre: 'Absence · ${a.dateDebut} au ${a.dateFin}',
                            sousTitre: libelleType(a.type),
                            motif: a.motif,
                            statut: a.statut,
                          )),
                    ],
                  ],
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

class _CarteTraitee extends StatelessWidget {
  const _CarteTraitee({
    required this.nom,
    required this.titre,
    required this.sousTitre,
    required this.statut,
    this.motif,
  });

  final String nom;
  final String titre;
  final String sousTitre;
  final String statut;
  final String? motif;

  @override
  Widget build(BuildContext context) {
    final estValidee = statut == 'validee';
    final couleur = estValidee ? Colors.green : Colors.red;
    final initiale = nom.isNotEmpty ? nom[0].toUpperCase() : '?';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: couleur.shade50,
            child: Text(initiale,
                style: TextStyle(color: couleur.shade800, fontWeight: FontWeight.w700, fontSize: 13)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nom, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 2),
                Text(titre, style: Theme.of(context).textTheme.bodySmall),
                Text(sousTitre, style: Theme.of(context).textTheme.bodySmall),
                if (motif != null && motif!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    '« ${motif!.trim()} »',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: couleur.shade50, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(estValidee ? Icons.check_circle_outline : Icons.cancel_outlined,
                    size: 12, color: couleur.shade900),
                const SizedBox(width: 4),
                Text(
                  libelleStatut(statut),
                  style: TextStyle(fontSize: 11, color: couleur.shade900, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}