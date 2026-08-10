import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/domain/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifiantController = TextEditingController();
  final _motDePasseController = TextEditingController();
  bool _chargement = false;
  String? _erreur;

  @override
  void dispose() {
    _identifiantController.dispose();
    _motDePasseController.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });

    try {
      await ref.read(authProvider.notifier).connecter(
            identifiant: _identifiantController.text.trim(),
            motDePasse: _motDePasseController.text,
          );

      if (!mounted) return;

      final session = ref.read(authProvider);
      if (session.estServiteur) {
        final repository = ref.read(authRepositoryProvider);
        final statutConsentement = await repository.getConsentStatus();
        if (!mounted) return;
        if (statutConsentement != 'accorde') {
          context.go('/consent');
        } else {
          context.go('/home');
        }
      } else {
        context.go('/home');
      }
    } on DioException catch (e) {
      final message = e.response?.data is Map
          ? (e.response?.data['message'] as String?)
          : null;
      setState(() => _erreur = message ?? 'Connexion impossible. Vérifiez vos identifiants.');
    } catch (e) {
      debugPrint('Erreur login: $e');
      setState(() => _erreur = 'Une erreur est survenue. Réessayez.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on, size: 48),
                  const SizedBox(height: 8),
                  Text('Pointage GPS', style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  const Text('Connectez-vous à votre compte'),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _identifiantController,
                    decoration: const InputDecoration(
                      labelText: 'Téléphone ou email',
                      hintText: '+225 07 00 00 00 00',
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _motDePasseController,
                    decoration: const InputDecoration(labelText: 'Mot de passe'),
                    obscureText: true,
                    onSubmitted: (_) => _chargement ? null : _seConnecter(),
                  ),
                  if (_erreur != null) ...[
                    const SizedBox(height: 12),
                    Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                  ],
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _chargement ? null : _seConnecter,
                      child: _chargement
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Se connecter'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => context.push('/register'),
                    child: const Text('Créer un compte'),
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