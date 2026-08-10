import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_fr.dart';
import '../data/presence_recherche.dart';
import '../domain/rapports_providers.dart';

class RechercheScreen extends ConsumerStatefulWidget {
  const RechercheScreen({super.key});

  @override
  ConsumerState<RechercheScreen> createState() => _RechercheScreenState();
}

class _RechercheScreenState extends ConsumerState<RechercheScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<PresenceRecherche> _resultats = [];
  bool _chargement = false;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _rechercher('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onTexteChange(String texte) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _rechercher(texte));
  }

  Future<void> _rechercher(String nom) async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      final resultats = await ref.read(rapportsRepositoryProvider).rechercher(nom: nom);
      if (!mounted) return;
      setState(() => _resultats = resultats);
    } catch (e) {
      debugPrint('Erreur recherche: $e');
      if (mounted) setState(() => _erreur = 'Impossible de charger les résultats.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recherche')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              onChanged: _onTexteChange,
              decoration: const InputDecoration(
                hintText: 'Rechercher par nom...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
            const SizedBox(height: 14),
            if (_chargement) const LinearProgressIndicator(),
            if (_erreur != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            Expanded(
              child: _resultats.isEmpty && !_chargement
                  ? const Center(child: Text('Aucun résultat.'))
                  : ListView.separated(
                      itemCount: _resultats.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _CarteResultat(item: _resultats[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CarteResultat extends StatelessWidget {
  const _CarteResultat({required this.item});

  final PresenceRecherche item;

  @override
  Widget build(BuildContext context) {
    final Color couleurFond;
    final Color couleurTexte;
    final String libelle;
    switch (item.statutFraude) {
      case 'suspect':
        couleurFond = Colors.orange.shade100;
        couleurTexte = Colors.orange.shade900;
        libelle = 'Suspect';
      case 'rejete':
        couleurFond = Colors.red.shade100;
        couleurTexte = Colors.red.shade900;
        libelle = 'Rejeté';
      case 'valide_responsable':
        couleurFond = Colors.blue.shade100;
        couleurTexte = Colors.blue.shade900;
        libelle = 'Validé';
      default:
        couleurFond = Colors.green.shade100;
        couleurTexte = Colors.green.shade900;
        libelle = 'Normal';
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nom, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  '${formatDateFr(DateTime.parse(item.date))} · ${formatHeure(item.heureArrivee)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: couleurFond, borderRadius: BorderRadius.circular(20)),
            child: Text(
              libelle,
              style: TextStyle(fontSize: 11, color: couleurTexte, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}