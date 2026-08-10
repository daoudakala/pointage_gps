import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/domain/auth_provider.dart';
import '../../organisation/data/app_user.dart';
import '../../organisation/domain/organisation_providers.dart';
import '../data/dashboard_data.dart';
import '../domain/categorie_stat.dart';
import '../domain/rapports_providers.dart';
import 'congregations_stat_screen.dart';
import 'departements_stat_screen.dart';
import 'personnes_stat_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _exportEnCours = false;
  bool _chargement = true;
  String? _erreur;
  DashboardData? _data;

  String? _departementId;
  String? _congregationId;
  CategorieStat? _categorieFiltre;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final data = await ref.read(rapportsRepositoryProvider).dashboard(
            departementId: _departementId,
            congregationId: _congregationId,
          );
      if (!mounted) return;
      setState(() => _data = data);
    } catch (e) {
      debugPrint('Erreur chargement dashboard: $e');
      if (mounted)
        setState(() => _erreur = 'Impossible de charger le tableau de bord.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _exporter() async {
    setState(() => _exportEnCours = true);
    try {
      final chemin = await ref.read(rapportsRepositoryProvider).exporterCsv();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export enregistré : $chemin')),
      );
    } catch (e) {
      debugPrint('Erreur export CSV: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'exporter. Réessayez.")),
        );
      }
    } finally {
      if (mounted) setState(() => _exportEnCours = false);
    }
  }

  void _ouvrirPersonnes(CategorieStat categorie) {
    final role = ref.read(authProvider).role;

    if (role == 'responsable') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PersonnesStatScreen(
              categorie: categorie, departementId: _departementId),
        ),
      );
      return;
    }

    if (_congregationId != null) {
      final listeCong = ref.read(congregationsProvider).valueOrNull ?? [];
      String nom = 'Congrégation';
      for (final c in listeCong) {
        if (c.id == _congregationId) {
          nom = c.nom;
          break;
        }
      }
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DepartementsStatScreen(
            categorie: categorie,
            congregationId: _congregationId!,
            nomCongregation: nom,
          ),
        ),
      );
      return;
    }

    if (_departementId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PersonnesStatScreen(
              categorie: categorie, departementId: _departementId),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
          builder: (_) => CongregationsStatScreen(categorie: categorie)),
    );
  }

  Future<void> _afficherMembresCongregation(
      String titre, List<AppUser> membres) async {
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
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer,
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

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authProvider);
    final afficherFiltreCongregation =
        session.role == 'admin' || session.role == 'pasteur';
    final afficherFiltreDepartement = session.role != 'responsable';
    final departements = ref.watch(departementsProvider);
    final congregations = ref.watch(congregationsProvider);
    final utilisateurs = ref.watch(utilisateursProvider);
    final afficherFiltres =
        afficherFiltreCongregation || afficherFiltreDepartement;

    return Scaffold(
      appBar: AppBar(title: const Text('Tableau de bord')),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
          children: [
            // --- Vue d'ensemble (en premier, agrandie) ---
            if (_chargement)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_erreur != null)
              Padding(padding: const EdgeInsets.all(16), child: Text(_erreur!))
            else if (_data != null) ...[
              _TitreSection(
                  icon: Icons.insights_outlined, titre: 'Vue d\'ensemble'),
              const SizedBox(height: 10),
              _buildCartes(_data!),
              const SizedBox(height: 24),
            ],

            // --- Filtres (juste en dessous) ---
            if (afficherFiltres)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withOpacity(0.5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.filter_alt_outlined,
                            size: 16,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text('Filtres',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                    fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (afficherFiltreCongregation)
                      congregations.when(
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                        data: (liste) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: DropdownButtonFormField<String?>(
                            value: _congregationId,
                            decoration: const InputDecoration(
                              labelText: 'Congrégation',
                              isDense: true,
                              filled: true,
                              border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.all(Radius.circular(8))),
                            ),
                            items: [
                              const DropdownMenuItem(
                                  value: null, child: Text('Toutes')),
                              ...liste.map((c) => DropdownMenuItem(
                                  value: c.id, child: Text(c.nom))),
                            ],
                            onChanged: (v) {
                              setState(() => _congregationId = v);
                              _charger();
                            },
                          ),
                        ),
                      ),
                    if (afficherFiltreDepartement)
                      departements.when(
                        loading: () => const SizedBox.shrink(),
                        error: (_, __) => const SizedBox.shrink(),
                        data: (liste) => DropdownButtonFormField<String?>(
                          value: _departementId,
                          decoration: const InputDecoration(
                            labelText: 'Département',
                            isDense: true,
                            filled: true,
                            border: OutlineInputBorder(
                                borderRadius:
                                    BorderRadius.all(Radius.circular(8))),
                          ),
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('Tous')),
                            ...liste.map((d) => DropdownMenuItem(
                                value: d.id, child: Text(d.nom))),
                          ],
                          onChanged: (v) {
                            setState(() => _departementId = v);
                            _charger();
                          },
                        ),
                      ),
                  ],
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Toutes les catégories'),
                  selected: _categorieFiltre == null,
                  onSelected: (_) => setState(() => _categorieFiltre = null),
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Présences'),
                  selected: _categorieFiltre == CategorieStat.presences,
                  onSelected: (_) => setState(
                      () => _categorieFiltre = CategorieStat.presences),
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.event_available_outlined, size: 16),
                  label: const Text('Absences justifiées'),
                  selected:
                      _categorieFiltre == CategorieStat.absencesJustifiees,
                  onSelected: (_) => setState(() =>
                      _categorieFiltre = CategorieStat.absencesJustifiees),
                ),
                ChoiceChip(
                  avatar: const Icon(Icons.block_outlined, size: 16),
                  label: const Text('Absences non justifiées'),
                  selected:
                      _categorieFiltre == CategorieStat.absencesNonJustifiees,
                  onSelected: (_) => setState(() =>
                      _categorieFiltre = CategorieStat.absencesNonJustifiees),
                ),
              ],
            ),

            // --- Par congrégation (admin/pasteur uniquement) ---
            if (afficherFiltreCongregation)
              congregations.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (listeCong) => utilisateurs.when(
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (listeUsers) {
                    if (listeCong.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 8),
                        _TitreSection(
                            icon: Icons.location_city_outlined,
                            titre: 'Dénombrement'),
                        const SizedBox(height: 10),
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.3,
                          children: listeCong.map((c) {
                            final membres = listeUsers
                                .where((u) =>
                                    u.congregationId == c.id &&
                                    !u.enAttenteValidation)
                                .toList();
                            return _CarteCongregationDash(
                              nom: c.nom,
                              valeur: membres.length,
                              onTap: () => _afficherMembresCongregation(
                                  'Membres — ${c.nom}', membres),
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),
              ),

            // --- Demandes + actions ---
            if (!_chargement && _erreur == null && _data != null) ...[
              const SizedBox(height: 24),
              _TitreSection(icon: Icons.inbox_outlined, titre: 'Demandes'),
              const SizedBox(height: 8),
              _LigneStat(
                icon: Icons.event_busy_outlined,
                couleur: Colors.amber,
                libelle: 'Absences en attente',
                valeur: _data!.absencesEnAttente,
                onTap: session.role == 'pasteur'
                    ? null
                    : () => context.push('/validation'),
              ),
              const SizedBox(height: 6),
              _LigneStat(
                icon: Icons.assignment_late_outlined,
                couleur: Colors.deepPurple,
                libelle: 'Permissions en attente',
                valeur: _data!.permissionsEnAttente,
                onTap: session.role == 'pasteur'
                    ? null
                    : () => context.push('/validation'),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => context.push('/recherche'),
                      icon: const Icon(Icons.search),
                      label: const Text('Rechercher'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _exportEnCours ? null : _exporter,
                      icon: _exportEnCours
                          ? const SizedBox(
                              height: 14,
                              width: 14,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.download_outlined),
                      label: const Text('Exporter'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCartes(DashboardData data) {
    final toutesLesCartes = [
      (
        categorie: CategorieStat.presences,
        valeur: data.presencesTotal,
        libelle: 'Présences',
        explication: 'Pointages enregistrés',
        couleur: Colors.green,
        icon: Icons.check_circle_outline,
      ),
      (
        categorie: CategorieStat.retards,
        valeur: data.presencesRetards,
        libelle: 'Retards',
        explication: 'Arrivées après l\'heure prévue',
        couleur: Colors.orange,
        icon: Icons.schedule_outlined,
      ),
      (
        categorie: CategorieStat.absencesJustifiees,
        valeur: data.absencesJustifiees,
        libelle: 'Absences justifiées',
        explication: 'Absent, avec déclaration validée',
        couleur: Colors.blue,
        icon: Icons.event_available_outlined,
      ),
      (
        categorie: CategorieStat.absencesNonJustifiees,
        valeur: data.absencesNonJustifiees,
        libelle: 'Absences non justifiées',
        explication: 'Absent, sans déclaration validée',
        couleur: Colors.red,
        icon: Icons.block_outlined,
      ),
    ];

    final cartesAffichees = _categorieFiltre == null
        ? toutesLesCartes
        : toutesLesCartes
            .where((c) => c.categorie == _categorieFiltre)
            .toList();

    return GridView.count(
      crossAxisCount: _categorieFiltre == null ? 2 : 1,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: _categorieFiltre == null ? 0.78 : 2.4,
      children: cartesAffichees
          .map((c) => _CarteStat(
                valeur: c.valeur,
                libelle: c.libelle,
                explication: c.explication,
                couleur: c.couleur,
                icon: c.icon,
                onTap: () => _ouvrirPersonnes(c.categorie),
              ))
          .toList(),
    );
  }
}

class _TitreSection extends StatelessWidget {
  const _TitreSection({required this.icon, required this.titre});

  final IconData icon;
  final String titre;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(titre,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _CarteStat extends StatelessWidget {
  const _CarteStat({
    required this.valeur,
    required this.libelle,
    required this.couleur,
    required this.icon,
    this.explication,
    this.onTap,
  });

  final int valeur;
  final String libelle;
  final MaterialColor couleur;
  final IconData icon;
  final String? explication;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: couleur.shade50,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(icon, size: 22, color: couleur.shade700),
                  Icon(Icons.chevron_right, size: 18, color: couleur.shade400),
                ],
              ),
              const SizedBox(height: 8),
              Text('$valeur',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: couleur.shade900)),
              const SizedBox(height: 2),
              Text(libelle,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: couleur.shade900)),
              if (explication != null) ...[
                const SizedBox(height: 2),
                Text(
                  explication!,
                  style: TextStyle(fontSize: 10.5, color: couleur.shade800),
                  maxLines: 2,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CarteCongregationDash extends StatelessWidget {
  const _CarteCongregationDash(
      {required this.nom, required this.valeur, required this.onTap});

  final String nom;
  final int valeur;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.teal.shade50,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(Icons.location_city_outlined,
                      size: 22, color: Colors.teal.shade700),
                  Icon(Icons.chevron_right,
                      size: 18, color: Colors.teal.shade400),
                ],
              ),
              const SizedBox(height: 8),
              Text('$valeur',
                  style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                      color: Colors.teal.shade900)),
              const SizedBox(height: 2),
              Text(
                nom,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.teal.shade900),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LigneStat extends StatelessWidget {
  const _LigneStat({
    required this.icon,
    required this.couleur,
    required this.libelle,
    required this.valeur,
    this.onTap,
  });

  final IconData icon;
  final MaterialColor couleur;
  final String libelle;
  final int valeur;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                    color: couleur.shade50,
                    borderRadius: BorderRadius.circular(8)),
                child: Icon(icon, size: 16, color: couleur.shade700),
              ),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(libelle, style: const TextStyle(fontSize: 13))),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                    color: couleur.shade50,
                    borderRadius: BorderRadius.circular(20)),
                child: Text(
                  '$valeur',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: couleur.shade900),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right,
                    size: 18, color: Theme.of(context).colorScheme.outline),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
