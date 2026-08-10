import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/serviteur_stat.dart';
import '../domain/categorie_stat.dart';
import '../domain/rapports_providers.dart';
import 'fiche_serviteur_screen.dart';

class PersonnesStatScreen extends ConsumerStatefulWidget {
  const PersonnesStatScreen({
    super.key,
    required this.categorie,
    this.dateDebut,
    this.dateFin,
    this.departementId,
    this.congregationId,
  });

  final CategorieStat categorie;
  final String? dateDebut;
  final String? dateFin;
  final String? departementId;
  final String? congregationId;

  @override
  ConsumerState<PersonnesStatScreen> createState() => _PersonnesStatScreenState();
}

class _PersonnesStatScreenState extends ConsumerState<PersonnesStatScreen> {
  bool _chargement = true;
  String? _erreur;
  List<ServiteurStat> _stats = [];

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
      final resultats = await ref.read(rapportsRepositoryProvider).statistiquesServiteurs(
            dateDebut: widget.dateDebut,
            dateFin: widget.dateFin,
            departementId: widget.departementId,
            congregationId: widget.congregationId,
          );
      final concernes = resultats.where((s) => widget.categorie.valeurPour(s) > 0).toList();
      concernes.sort((a, b) => widget.categorie.valeurPour(b).compareTo(widget.categorie.valeurPour(a)));
      if (!mounted) return;
      setState(() => _stats = concernes);
    } catch (e) {
      debugPrint('Erreur chargement personnes stat: $e');
      if (mounted) setState(() => _erreur = 'Impossible de charger la liste.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final couleur = widget.categorie.couleur;

    return Scaffold(
      appBar: AppBar(title: Text(widget.categorie.titre)),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: _chargement
            ? const Center(child: CircularProgressIndicator())
            : _erreur != null
                ? Center(child: Text(_erreur!))
                : _stats.isEmpty
                    ? Center(child: Text('Personne n\'est concerné par "${widget.categorie.titre}" sur cette période.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _stats.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final stat = _stats[index];
                          final valeur = widget.categorie.valeurPour(stat);
                          return InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => FicheServiteurScreen(
                                  userId: stat.userId,
                                  nom: stat.nom,
                                  dateDebut: widget.dateDebut,
                                  dateFin: widget.dateFin,
                                ),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(stat.nom, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: couleur.shade50,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '$valeur',
                                      style: TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w600, color: couleur.shade900),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}