import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_fr.dart';
import '../data/serviteur_stat.dart';
import '../domain/rapports_providers.dart';
import 'fiche_serviteur_screen.dart';

enum _Tri { retards, presences, nom }

class ServiteursStatsScreen extends ConsumerStatefulWidget {
  const ServiteursStatsScreen({super.key});

  @override
  ConsumerState<ServiteursStatsScreen> createState() =>
      _ServiteursStatsScreenState();
}

class _ServiteursStatsScreenState extends ConsumerState<ServiteursStatsScreen> {
  late DateTime _dateDebut;
  late DateTime _dateFin;
  _Tri _tri = _Tri.retards;

  bool _chargement = true;
  String? _erreur;
  List<ServiteurStat> _stats = [];

  @override
  void initState() {
    super.initState();
    _dateFin = DateTime.now();
    _dateDebut = _dateFin.subtract(const Duration(days: 30));
    _charger();
  }

  String _fmt(DateTime d) => d.toIso8601String().substring(0, 10);

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final resultats =
          await ref.read(rapportsRepositoryProvider).statistiquesServiteurs(
                dateDebut: _fmt(_dateDebut),
                dateFin: _fmt(_dateFin),
              );
      if (!mounted) return;
      setState(() => _stats = resultats);
    } catch (e) {
      debugPrint('Erreur chargement statistiques serviteurs: $e');
      if (mounted)
        setState(() => _erreur = 'Impossible de charger les statistiques.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  Future<void> _choisirPeriode() async {
    final plage = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _dateDebut, end: _dateFin),
    );
    if (plage == null) return;
    setState(() {
      _dateDebut = plage.start;
      _dateFin = plage.end;
    });
    _charger();
  }

  List<ServiteurStat> get _statsTriees {
    final copie = [..._stats];
    switch (_tri) {
      case _Tri.retards:
        copie.sort((a, b) => b.nombreRetards.compareTo(a.nombreRetards));
      case _Tri.presences:
        copie.sort((a, b) => b.nombrePresences.compareTo(a.nombrePresences));
      case _Tri.nom:
        copie.sort((a, b) => a.nom.compareTo(b.nom));
    }
    return copie;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mes serviteurs')),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(12),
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
                OutlinedButton.icon(
                  onPressed: _choisirPeriode,
                  icon: const Icon(Icons.date_range, size: 16),
                  label: Text('${_fmt(_dateDebut)} → ${_fmt(_dateFin)}',
                      overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.sort,
                        size: 16,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 6),
                    Text('Trier par',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(width: 8),
                    DropdownButton<_Tri>(
                      value: _tri,
                      isDense: true,
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(
                            value: _Tri.retards, child: Text('Retards')),
                        DropdownMenuItem(
                            value: _Tri.presences, child: Text('Présences')),
                        DropdownMenuItem(value: _Tri.nom, child: Text('Nom')),
                      ],
                      onChanged: (v) => setState(() => _tri = v ?? _tri),
                    ),
                  ],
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
              child: Text(_erreur!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            )
          else if (_stats.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: Center(child: Text('Aucun serviteur pour le moment.')),
            )
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _charger,
                child: ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                      16, 0, 16, 16 + MediaQuery.of(context).padding.bottom),
                  itemCount: _statsTriees.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _CarteServiteur(
                    stat: _statsTriees[index],
                    dateDebut: _fmt(_dateDebut),
                    dateFin: _fmt(_dateFin),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CarteServiteur extends StatelessWidget {
  const _CarteServiteur(
      {required this.stat, required this.dateDebut, required this.dateFin});

  final ServiteurStat stat;
  final String dateDebut;
  final String dateFin;

  MaterialColor get _couleurAvatar {
    if (stat.absencesNonJustifiees > 0) return Colors.red;
    if (stat.nombreRetards > 0) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final initiale = stat.nom.isNotEmpty ? stat.nom[0].toUpperCase() : '?';
    final couleur = _couleurAvatar;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => FicheServiteurScreen(
              userId: stat.userId,
              nom: stat.nom,
              dateDebut: dateDebut,
              dateFin: dateFin,
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border:
                Border.all(color: Theme.of(context).colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: couleur.shade50,
                child: Text(
                  initiale,
                  style: TextStyle(
                      color: couleur.shade800,
                      fontWeight: FontWeight.w700,
                      fontSize: 14),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stat.nom,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Badge(
                          icon: Icons.check_circle_outline,
                          texte: '${stat.nombrePresences} présence(s)',
                          couleur: Colors.green,
                        ),
                        if (stat.nombreRetards > 0)
                          _Badge(
                            icon: Icons.schedule,
                            texte:
                                '${stat.nombreRetards} retard(s) · ${formatDureeMinutes(stat.minutesRetardTotal)}',
                            couleur: Colors.orange,
                          ),
                        if (stat.absencesJustifiees > 0)
                          _Badge(
                            icon: Icons.event_busy,
                            texte:
                                '${stat.absencesJustifiees} absence(s) justifiée(s)',
                            couleur: Colors.blue,
                          ),
                        if (stat.absencesNonJustifiees > 0)
                          _Badge(
                            icon: Icons.block,
                            texte:
                                '${stat.absencesNonJustifiees} absence(s) non justifiée(s)',
                            couleur: Colors.red,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right,
                  size: 18, color: Theme.of(context).colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(
      {required this.icon, required this.texte, required this.couleur});

  final IconData icon;
  final String texte;
  final MaterialColor couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: couleur.shade50, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: couleur.shade900),
          const SizedBox(width: 4),
          Text(texte, style: TextStyle(fontSize: 11, color: couleur.shade900)),
        ],
      ),
    );
  }
}
