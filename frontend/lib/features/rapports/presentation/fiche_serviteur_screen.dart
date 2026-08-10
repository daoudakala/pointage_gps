import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_fr.dart';
import '../data/fiche_serviteur.dart';
import '../domain/rapports_providers.dart';

class FicheServiteurScreen extends ConsumerStatefulWidget {
  const FicheServiteurScreen({
    super.key,
    required this.userId,
    required this.nom,
    this.dateDebut,
    this.dateFin,
  });

  final String userId;
  final String nom;
  final String? dateDebut;
  final String? dateFin;

  @override
  ConsumerState<FicheServiteurScreen> createState() =>
      _FicheServiteurScreenState();
}

class _FicheServiteurScreenState extends ConsumerState<FicheServiteurScreen> {
  bool _chargement = true;
  String? _erreur;
  FicheServiteur? _fiche;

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
      final fiche = await ref.read(rapportsRepositoryProvider).ficheServiteur(
            widget.userId,
            dateDebut: widget.dateDebut,
            dateFin: widget.dateFin,
          );
      if (!mounted) return;
      setState(() => _fiche = fiche);
    } catch (e) {
      debugPrint('Erreur chargement fiche serviteur: $e');
      if (mounted) setState(() => _erreur = 'Impossible de charger la fiche.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.nom)),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: _chargement
            ? const Center(child: CircularProgressIndicator())
            : _erreur != null
                ? Center(child: Text(_erreur!))
                : _buildContenu(context, _fiche!),
      ),
    );
  }

  Widget _buildContenu(BuildContext context, FicheServiteur fiche) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: _Resume(
                valeur: fiche.presences.length,
                libelle: 'Présences',
                couleur: Colors.green,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Resume(
                valeur:
                    fiche.presences.where((p) => p.retardMinutes > 0).length,
                libelle: 'Retards',
                couleur: Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Resume(
                valeur: fiche.absencesJustifiees.length,
                libelle: 'Justifiées',
                couleur: Colors.blue,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Resume(
                valeur: fiche.absencesNonJustifiees.length,
                libelle: 'Non justifiées',
                couleur: Colors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (fiche.presences.isNotEmpty) ...[
          Text('Présences', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ...fiche.presences.map((p) => _LigneDate(
                date: formatDateFr(DateTime.parse(p.date)),
                sousTitre:
                    'Arrivée à ${formatHeure(DateTime.parse(p.heureArrivee))}'
                    '${p.retardMinutes > 0 ? " · ${formatDureeMinutes(p.retardMinutes)} de retard" : ""}',
                couleur: p.retardMinutes > 0 ? Colors.orange : Colors.green,
              )),
          const SizedBox(height: 16),
        ],
        if (fiche.absencesJustifiees.isNotEmpty) ...[
          Text('Absences justifiées',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ...fiche.absencesJustifiees.map(
            (d) => _LigneDate(
                date: formatDateFr(DateTime.parse(d)), couleur: Colors.blue),
          ),
          const SizedBox(height: 16),
        ],
        if (fiche.absencesNonJustifiees.isNotEmpty) ...[
          Text('Absences non justifiées',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ...fiche.absencesNonJustifiees.map(
            (d) => _LigneDate(
                date: formatDateFr(DateTime.parse(d)), couleur: Colors.red),
          ),
        ],
        if (fiche.presences.isEmpty &&
            fiche.absencesJustifiees.isEmpty &&
            fiche.absencesNonJustifiees.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: Text('Aucune donnée sur cette période.')),
          ),
      ],
    );
  }
}

class _Resume extends StatelessWidget {
  const _Resume(
      {required this.valeur, required this.libelle, required this.couleur});

  final int valeur;
  final String libelle;
  final MaterialColor couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: couleur.shade50, borderRadius: BorderRadius.circular(8)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$valeur',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: couleur.shade900)),
          Text(libelle,
              style: TextStyle(fontSize: 11, color: couleur.shade900)),
        ],
      ),
    );
  }
}

class _LigneDate extends StatelessWidget {
  const _LigneDate({required this.date, this.sousTitre, required this.couleur});

  final String date;
  final String? sousTitre;
  final MaterialColor couleur;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: couleur.shade400, width: 3)),
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(date,
              style:
                  const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
          if (sousTitre != null)
            Text(sousTitre!, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
