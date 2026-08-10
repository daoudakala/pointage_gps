import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/option_liste.dart';
import '../domain/auth_provider.dart';

const _grades = [
  ('membre', 'Membre'),
  ('responsable_departement', 'Responsable département'),
];

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nomController = TextEditingController();
  final _telephoneController = TextEditingController();
  final _motDePasseController = TextEditingController();

  bool _chargement = false;
  bool _chargementListes = true;
  String? _erreur;

  List<OptionListe> _departements = [];
  List<OptionListe> _congregations = [];
  String? _departementId;
  String _grade = 'membre';
  String? _congregationId;

  @override
  void initState() {
    super.initState();
    _chargerListes();
  }

  @override
  void dispose() {
    _nomController.dispose();
    _telephoneController.dispose();
    _motDePasseController.dispose();
    super.dispose();
  }

  Future<void> _chargerListes() async {
    try {
      final repository = ref.read(authRepositoryProvider);
      final resultats = await Future.wait([
        repository.departementsPublics(),
        repository.congregationsPubliques(),
      ]);
      if (!mounted) return;
      setState(() {
        _departements = resultats[0];
        _congregations = resultats[1];
      });
    } catch (e) {
      debugPrint('Erreur chargement listes inscription: $e');
      if (mounted) {
        setState(() => _erreur = 'Impossible de charger les listes. Vérifie ta connexion et réessaie.');
      }
    } finally {
      if (mounted) setState(() => _chargementListes = false);
    }
  }

  Future<void> _creerCompte() async {
    if (_departementId == null || _congregationId == null) {
      setState(() => _erreur = 'Sélectionne un département et une congrégation.');
      return;
    }

    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      await ref.read(authRepositoryProvider).register(
            nom: _nomController.text.trim(),
            telephone: _telephoneController.text.trim(),
            motDePasse: _motDePasseController.text,
            departementId: _departementId!,
            grade: _grade,
            congregationId: _congregationId!,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compte créé. Il doit être validé avant la première connexion.'),
        ),
      );
      context.pop();
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? (e.response?.data['message'] as String?)
          : null;
      setState(() => _erreur = message ?? 'Inscription impossible. Réessayez.');
    } catch (e) {
      debugPrint('Erreur inscription: $e');
      setState(() => _erreur = 'Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Créer un compte')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: _chargementListes
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _nomController,
                          decoration: const InputDecoration(labelText: 'Nom complet'),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _telephoneController,
                          decoration: const InputDecoration(
                            labelText: 'Téléphone',
                            hintText: '+225 07 00 00 00 00',
                          ),
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _motDePasseController,
                          decoration: const InputDecoration(
                            labelText: 'Mot de passe',
                            helperText: 'Au moins 8 caractères',
                          ),
                          obscureText: true,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _departementId,
                          decoration: const InputDecoration(labelText: 'Département'),
                          items: _departements
                              .map((d) => DropdownMenuItem(value: d.id, child: Text(d.nom)))
                              .toList(),
                          onChanged: (v) => setState(() => _departementId = v),
                          validator: (v) => v == null ? 'Requis' : null,
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _grade,
                          decoration: const InputDecoration(labelText: 'Grade'),
                          items: _grades
                              .map((g) => DropdownMenuItem(value: g.$1, child: Text(g.$2)))
                              .toList(),
                          onChanged: (v) => setState(() => _grade = v ?? _grade),
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          value: _congregationId,
                          decoration: const InputDecoration(labelText: 'Congrégation'),
                          items: _congregations
                              .map((c) => DropdownMenuItem(value: c.id, child: Text(c.nom)))
                              .toList(),
                          onChanged: (v) => setState(() => _congregationId = v),
                        ),
                        if (_erreur != null) ...[
                          const SizedBox(height: 12),
                          Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                        ],
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: _chargement ? null : _creerCompte,
                          child: _chargement
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Créer mon compte'),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}