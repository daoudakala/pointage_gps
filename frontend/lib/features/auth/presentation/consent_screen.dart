import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/domain/auth_provider.dart';

const _versionPolitiqueConfidentialite = '1.0';

class ConsentScreen extends ConsumerStatefulWidget {
  const ConsentScreen({super.key});

  @override
  ConsumerState<ConsentScreen> createState() => _ConsentScreenState();
}

class _ConsentScreenState extends ConsumerState<ConsentScreen> {
  bool _chargement = false;

  Future<void> _repondre(bool accorde) async {
    setState(() => _chargement = true);
    try {
      await ref.read(authRepositoryProvider).setConsent(
            accorde: accorde,
            version: _versionPolitiqueConfidentialite,
          );
      if (!mounted) return;

      if (accorde) {
        context.go('/permission-info');
      } else {
        context.go('/home');
      }
    } catch (e) {
      debugPrint('Erreur consentement: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Une erreur est survenue. Réessayez.')),
      );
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
                  const Icon(Icons.location_on_outlined, size: 48),
                  const SizedBox(height: 12),
                  Text(
                    'Autoriser la géolocalisation',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Votre position sert uniquement à détecter automatiquement '
                    'votre arrivée au lieu de service, pendant les horaires '
                    'prévus. Aucun suivi permanent de vos déplacements.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  const _PointConsentement(
                    icon: Icons.access_time,
                    texte: 'Utilisée seulement pendant les horaires de service',
                  ),
                  const SizedBox(height: 8),
                  const _PointConsentement(
                    icon: Icons.visibility_off_outlined,
                    texte: 'Jamais de suivi en dehors de ce cadre',
                  ),
                  const SizedBox(height: 8),
                  const _PointConsentement(
                    icon: Icons.replay_outlined,
                    texte: 'Vous pouvez retirer votre accord à tout moment',
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Politique de confidentialité — version $_versionPolitiqueConfidentialite',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _chargement ? null : () => _repondre(true),
                      child: const Text("J'accepte"),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _chargement ? null : () => _repondre(false),
                      child: const Text("Refuser pour l'instant"),
                    ),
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

class _PointConsentement extends StatelessWidget {
  const _PointConsentement({required this.icon, required this.texte});

  final IconData icon;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.secondary),
        const SizedBox(width: 10),
        Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodySmall)),
      ],
    );
  }
}