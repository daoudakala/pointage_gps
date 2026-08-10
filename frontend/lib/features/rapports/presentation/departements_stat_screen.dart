import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../organisation/data/departement.dart';
import '../../organisation/domain/organisation_providers.dart';
import '../data/serviteur_stat.dart';
import '../domain/categorie_stat.dart';
import '../domain/rapports_providers.dart';
import 'carte_niveau.dart';
import 'personnes_stat_screen.dart';

class DepartementsStatScreen extends ConsumerStatefulWidget {
  const DepartementsStatScreen({
    super.key,
    required this.categorie,
    required this.congregationId,
    required this.nomCongregation,
  });

  final CategorieStat categorie;
  final String congregationId;
  final String nomCongregation;

  @override
  ConsumerState<DepartementsStatScreen> createState() => _DepartementsStatScreenState();
}

class _DepartementsStatScreenState extends ConsumerState<DepartementsStatScreen> {
  bool _chargement = true;
  String? _erreur;
  List<({Departement departement, int valeur})> _lignes = [];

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
        ref.read(rapportsRepositoryProvider).statistiquesServiteurs(congregationId: widget.congregationId),
        ref.read(organisationRepositoryProvider).departements(),
      ]);
      final stats = resultats[0] as List<ServiteurStat>;
      final departements = resultats[1] as List<Departement>;

      final lignes = <({Departement departement, int valeur})>[];
      for (final d in departements) {
        final total = stats
            .where((s) => s.departementId == d.id)
            .fold<int>(0, (somme, s) => somme + widget.categorie.valeurPour(s));
        if (total > 0) lignes.add((departement: d, valeur: total));
      }
      lignes.sort((a, b) => b.valeur.compareTo(a.valeur));

      if (!mounted) return;
      setState(() => _lignes = lignes);
    } catch (e) {
      debugPrint('Erreur chargement départements stat: $e');
      if (mounted) setState(() => _erreur = 'Impossible de charger les données.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final couleur = widget.categorie.couleur;

    return Scaffold(
      appBar: AppBar(title: Text(widget.nomCongregation)),
      body: _chargement
          ? const Center(child: CircularProgressIndicator())
          : _erreur != null
              ? Center(child: Text(_erreur!))
              : _lignes.isEmpty
                  ? Center(
                      child: Text(
                        'Personne n\'est concerné par "${widget.categorie.titre}" dans cette congrégation.',
                        textAlign: TextAlign.center,
                      ),
                    )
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
                            icon: Icons.corporate_fare_outlined,
                            iconeCouleur: Colors.indigo,
                            nom: ligne.departement.nom,
                            valeur: ligne.valeur,
                            valeurCouleur: couleur,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PersonnesStatScreen(
                                  categorie: widget.categorie,
                                  departementId: ligne.departement.id,
                                  congregationId: widget.congregationId,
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