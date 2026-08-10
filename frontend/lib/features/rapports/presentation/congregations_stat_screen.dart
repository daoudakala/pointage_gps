import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../organisation/data/congregation.dart';
import '../../organisation/domain/organisation_providers.dart';
import '../data/serviteur_stat.dart';
import '../domain/categorie_stat.dart';
import '../domain/rapports_providers.dart';
import 'carte_niveau.dart';
import 'departements_stat_screen.dart';

class CongregationsStatScreen extends ConsumerStatefulWidget {
  const CongregationsStatScreen({super.key, required this.categorie});

  final CategorieStat categorie;

  @override
  ConsumerState<CongregationsStatScreen> createState() => _CongregationsStatScreenState();
}

class _CongregationsStatScreenState extends ConsumerState<CongregationsStatScreen> {
  bool _chargement = true;
  String? _erreur;
  List<({Congregation congregation, int valeur})> _lignes = [];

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
      final resultats = await Future.wait([
        ref.read(rapportsRepositoryProvider).statistiquesServiteurs(),
        ref.read(organisationRepositoryProvider).congregations(),
      ]);
      final stats = resultats[0] as List<ServiteurStat>;
      final congregations = resultats[1] as List<Congregation>;

      final lignes = <({Congregation congregation, int valeur})>[];
      for (final c in congregations) {
        final total = stats
            .where((s) => s.congregationId == c.id)
            .fold<int>(0, (somme, s) => somme + widget.categorie.valeurPour(s));
        if (total > 0) lignes.add((congregation: c, valeur: total));
      }
      lignes.sort((a, b) => b.valeur.compareTo(a.valeur));

      if (!mounted) return;
      setState(() => _lignes = lignes);
    } catch (e) {
      debugPrint('Erreur chargement congrégations stat: $e');
      if (mounted) setState(() => _erreur = 'Impossible de charger les données.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final couleur = widget.categorie.couleur;

    return Scaffold(
      appBar: AppBar(title: Text(widget.categorie.titre)),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
              ? Center(child: Text(_erreur!))
              : _lignes.isEmpty
                  ? Center(child: Text('Personne n\'est concerné par "${widget.categorie.titre}".'))
                  : RefreshIndicator(
                      onRefresh: _charger,
                      child: GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.3,
                        ),
                        itemCount: _lignes.length,
                        itemBuilder: (context, index) {
                          final ligne = _lignes[index];
                          return CarteNiveau(
                            icon: Icons.location_city_outlined,
                            iconeCouleur: Colors.teal,
                            nom: ligne.congregation.nom,
                            valeur: ligne.valeur,
                            valeurCouleur: couleur,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DepartementsStatScreen(
                                  categorie: widget.categorie,
                                  congregationId: ligne.congregation.id,
                                  nomCongregation: ligne.congregation.nom,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}