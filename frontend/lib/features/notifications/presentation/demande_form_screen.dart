import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/libelles.dart';
import '../domain/notifications_providers.dart';

enum _Categorie { permission, absence }

class DemandeFormScreen extends ConsumerStatefulWidget {
  const DemandeFormScreen({super.key});

  @override
  ConsumerState<DemandeFormScreen> createState() => _DemandeFormScreenState();
}

class _DemandeFormScreenState extends ConsumerState<DemandeFormScreen> {
  _Categorie _categorie = _Categorie.permission;
  String _type = 'mission';
  DateTime? _dateDebut;
  DateTime? _dateFin;
  final _motifController = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  static const _typesDisponibles = ['maladie', 'mission', 'voyage', 'conge', 'formation', 'autre'];

  @override
  void dispose() {
    _motifController.dispose();
    super.dispose();
  }

  Future<void> _choisirDate({required bool debut}) async {
    final choisie = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (choisie == null) return;
    setState(() {
      if (debut) {
        _dateDebut = choisie;
      } else {
        _dateFin = choisie;
      }
    });
  }

  Future<void> _envoyer() async {
    if (_dateDebut == null || _dateFin == null) {
      setState(() => _erreur = 'Sélectionne une date de début et de fin.');
      return;
    }
    if (_categorie == _Categorie.permission && _motifController.text.trim().length < 5) {
      setState(() => _erreur = 'Le motif doit contenir au moins 5 caractères pour une permission.');
      return;
    }

    setState(() {
      _chargement = true;
      _erreur = null;
    });

    final dateDebutStr = _dateDebut!.toIso8601String().substring(0, 10);
    final dateFinStr = _dateFin!.toIso8601String().substring(0, 10);

    try {
      final repository = ref.read(notificationsRepositoryProvider);
      if (_categorie == _Categorie.permission) {
        await repository.soumettrePermission(
          type: _type,
          dateDebut: dateDebutStr,
          dateFin: dateFinStr,
          motif: _motifController.text.trim(),
        );
      } else {
        await repository.declarerAbsence(
          type: _type,
          dateDebut: dateDebutStr,
          dateFin: dateFinStr,
          motif: _motifController.text.trim().isEmpty ? null : _motifController.text.trim(),
        );
      }

      ref.invalidate(mesDemandesProvider);
      if (mounted) Navigator.of(context).pop(true);
    } on DioException catch (e) {
      final message = e.response?.data is Map ? (e.response?.data['message']) : null;
      setState(() => _erreur = message?.toString() ?? "Impossible d'envoyer la demande.");
    } catch (e) {
      debugPrint('Erreur envoi demande: $e');
      setState(() => _erreur = 'Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nouvelle demande')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Type', style: TextStyle(fontSize: 13, color: Colors.grey)),
              const SizedBox(height: 6),
              SegmentedButton<_Categorie>(
                segments: const [
                  ButtonSegment(value: _Categorie.permission, label: Text('Permission')),
                  ButtonSegment(value: _Categorie.absence, label: Text('Absence')),
                ],
                selected: {_categorie},
                onSelectionChanged: (s) => setState(() => _categorie = s.first),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _type,
                decoration: const InputDecoration(labelText: 'Motif'),
                items: _typesDisponibles
                    .map((t) => DropdownMenuItem(value: t, child: Text(libelleType(t))))
                    .toList(),
                onChanged: (v) => setState(() => _type = v ?? _type),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _choisirDate(debut: true),
                      child: Text(_dateDebut == null
                          ? 'Du'
                          : _dateDebut!.toIso8601String().substring(0, 10)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _choisirDate(debut: false),
                      child: Text(
                          _dateFin == null ? 'Au' : _dateFin!.toIso8601String().substring(0, 10)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _motifController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: _categorie == _Categorie.permission ? 'Détails (obligatoire)' : 'Détails (optionnel)',
                  hintText: 'Précisez si besoin...',
                ),
              ),
              if (_erreur != null) ...[
                const SizedBox(height: 12),
                Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _chargement ? null : _envoyer,
                child: _chargement
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Envoyer la demande'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}