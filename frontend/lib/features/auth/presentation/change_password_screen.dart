import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_provider.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _ancienController = TextEditingController();
  final _nouveauController = TextEditingController();
  final _confirmationController = TextEditingController();

  bool _chargement = false;
  String? _erreur;
  bool _succes = false;

  @override
  void dispose() {
    _ancienController.dispose();
    _nouveauController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() {
      _erreur = null;
      _succes = false;
    });

    if (_ancienController.text.isEmpty) {
      setState(() => _erreur = 'Renseigne ton mot de passe actuel.');
      return;
    }
    if (_nouveauController.text.length < 8) {
      setState(() => _erreur = 'Le nouveau mot de passe doit contenir au moins 8 caractères.');
      return;
    }
    if (_nouveauController.text != _confirmationController.text) {
      setState(() => _erreur = 'La confirmation ne correspond pas au nouveau mot de passe.');
      return;
    }

    setState(() => _chargement = true);
    try {
      await ref.read(authRepositoryProvider).changerMotDePasse(
            ancienMotDePasse: _ancienController.text,
            nouveauMotDePasse: _nouveauController.text,
          );
      if (!mounted) return;
      setState(() => _succes = true);
      _ancienController.clear();
      _nouveauController.clear();
      _confirmationController.clear();
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      setState(() {
        _erreur = code == 401
            ? 'Le mot de passe actuel est incorrect.'
            : 'Impossible de changer le mot de passe. Réessaie.';
      });
    } catch (e) {
      debugPrint('Erreur changement de mot de passe: $e');
      setState(() => _erreur = 'Une erreur est survenue. Réessaie.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Changer mon mot de passe')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _ancienController,
                decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _nouveauController,
                decoration: const InputDecoration(
                  labelText: 'Nouveau mot de passe',
                  helperText: 'Au moins 8 caractères',
                ),
                obscureText: true,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _confirmationController,
                decoration: const InputDecoration(labelText: 'Confirme le nouveau mot de passe'),
                obscureText: true,
              ),
              if (_erreur != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, size: 16, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_erreur!, style: TextStyle(color: Colors.red.shade900, fontSize: 12.5))),
                    ],
                  ),
                ),
              ],
              if (_succes) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: Colors.green.shade50, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline, size: 16, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text('Mot de passe changé avec succès.',
                            style: TextStyle(fontSize: 12.5, color: Colors.green)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _chargement ? null : _valider,
                icon: _chargement
                    ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: const Text('Enregistrer'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}