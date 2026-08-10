import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/presence_providers.dart';

class ManualConfirmSheet extends ConsumerStatefulWidget {
  const ManualConfirmSheet({super.key, required this.zoneId});

  final String zoneId;

  @override
  ConsumerState<ManualConfirmSheet> createState() => _ManualConfirmSheetState();
}

class _ManualConfirmSheetState extends ConsumerState<ManualConfirmSheet> {
  bool _chargement = false;
  String? _erreur;

  Future<void> _confirmer() async {
    setState(() {
      _chargement = true;
      _erreur = null;
    });
    try {
      await ref.read(confirmationManuelleProvider).confirmer(zoneId: widget.zoneId);
      await ref.read(syncServiceProvider).synchroniser();
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Erreur confirmation manuelle: $e');
      setState(() => _erreur = "Impossible d'enregistrer votre position. Réessayez.");
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.help_outline, size: 40),
          const SizedBox(height: 12),
          Text('Confirmer votre présence', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          const Text(
            "Nous n'avons pas pu détecter automatiquement votre arrivée. Êtes-vous sur place ?",
            textAlign: TextAlign.center,
          ),
          if (_erreur != null) ...[
            const SizedBox(height: 12),
            Text(_erreur!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _chargement ? null : _confirmer,
              child: _chargement
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Oui, je suis sur place'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _chargement ? null : () => Navigator.of(context).pop(false),
              child: const Text('Annuler'),
            ),
          ),
        ],
      ),
    );
  }
}