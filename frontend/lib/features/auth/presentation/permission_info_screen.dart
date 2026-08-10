import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presence/domain/presence_providers.dart';

class PermissionInfoScreen extends ConsumerStatefulWidget {
  const PermissionInfoScreen({super.key});

  @override
  ConsumerState<PermissionInfoScreen> createState() => _PermissionInfoScreenState();
}

class _PermissionInfoScreenState extends ConsumerState<PermissionInfoScreen> {
  bool _chargement = false;

  Future<void> _continuer() async {
    setState(() => _chargement = true);
    await ref.read(geofenceServiceProvider).demanderPermissions();
    if (mounted) context.go('/home');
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
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
                    child: Icon(
                      Icons.check_circle_outline,
                      size: 32,
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pointage automatique, sans y penser',
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pour détecter votre arrivée même téléphone verrouillé, '
                    'l\'écran suivant vous demandera "Toujours autoriser" '
                    'plutôt que "Uniquement pendant l\'utilisation".',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  const _CartePedagogique(
                    icon: Icons.check,
                    iconColor: Colors.green,
                    texte: 'Choisissez "Toujours autoriser" à l\'étape suivante',
                  ),
                  const SizedBox(height: 10),
                  const _CartePedagogique(
                    icon: Icons.close,
                    iconColor: Colors.red,
                    texte: 'Ne fermez pas l\'app depuis le multitâche après l\'avoir ouverte',
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _chargement ? null : _continuer,
                      child: _chargement
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Continuer'),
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

class _CartePedagogique extends StatelessWidget {
  const _CartePedagogique({
    required this.icon,
    required this.iconColor,
    required this.texte,
  });

  final IconData icon;
  final Color iconColor;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(child: Text(texte, style: Theme.of(context).textTheme.bodySmall)),
        ],
      ),
    );
  }
}