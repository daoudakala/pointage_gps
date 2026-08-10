import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../organisation/domain/organisation_providers.dart';
import '../../programmes/data/programme.dart';
import '../../programmes/domain/programmes_providers.dart';
import '../domain/presence_providers.dart';

class SaisieManuelleScreen extends ConsumerStatefulWidget {
  const SaisieManuelleScreen({super.key});

  @override
  ConsumerState<SaisieManuelleScreen> createState() =>
      _SaisieManuelleScreenState();
}

class _SaisieManuelleScreenState extends ConsumerState<SaisieManuelleScreen> {
  String? _userId;
  String? _programmeId;
  DateTime _date = DateTime.now();
  TimeOfDay _heure = TimeOfDay.now();
  bool _chargement = false;
  String? _erreur;
  String? _succes;

  String _fmtDate(DateTime d) => d.toIso8601String().substring(0, 10);
  String _fmtHeure(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  DateTime get _horodatageUtc {
    final local = DateTime(
        _date.year, _date.month, _date.day, _heure.hour, _heure.minute);
    return local.toUtc();
  }

  Future<void> _enregistrer() async {
    if (_userId == null || _programmeId == null) {
      setState(() => _erreur = 'Sélectionne un serviteur et un programme.');
      return;
    }

    setState(() {
      _chargement = true;
      _erreur = null;
      _succes = null;
    });

    try {
      await ref.read(presenceRepositoryProvider).saisieManuelle(
            userId: _userId!,
            programmeId: _programmeId!,
            date: _horodatageUtc.toIso8601String().substring(0, 10),
            heure:
                '${_horodatageUtc.hour.toString().padLeft(2, '0')}:${_horodatageUtc.minute.toString().padLeft(2, '0')}',
          );
      if (!mounted) return;
      setState(() => _succes = 'Présence enregistrée avec succès.');
    } on DioException catch (e) {
      final message =
          e.response?.data is Map ? e.response?.data['message'] : null;
      setState(() => _erreur =
          message?.toString() ?? "Impossible d'enregistrer la présence.");
    } catch (e) {
      debugPrint('Erreur saisie manuelle: $e');
      setState(() => _erreur = 'Une erreur est survenue. Réessaie.');
    } finally {
      if (mounted) setState(() => _chargement = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final utilisateurs = ref.watch(utilisateursProvider);
    final programmes = ref.watch(programmesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Pointer un serviteur')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
              20, 20, 20, 20 + MediaQuery.of(context).padding.bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.lightGreen.shade50,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.how_to_reg_outlined,
                        size: 20, color: Colors.lightGreen.shade800),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        "Pour un serviteur qui n'a pas de smartphone — enregistre sa présence directement.",
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _LabelChamp(icon: Icons.person_outline, texte: 'Serviteur'),
              const SizedBox(height: 6),
              utilisateurs.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Text('Erreur chargement serviteurs : $err'),
                data: (liste) {
                  final serviteurs = liste
                      .where((u) =>
                          u.role == 'serviteur' && !u.enAttenteValidation)
                      .toList();
                  if (serviteurs.isEmpty) {
                    return const Text('Aucun serviteur disponible.');
                  }
                  return DropdownButtonFormField<String>(
                    value: _userId,
                    decoration:
                        const InputDecoration(isDense: true, filled: true),
                    items: serviteurs
                        .map((u) =>
                            DropdownMenuItem(value: u.id, child: Text(u.nom)))
                        .toList(),
                    onChanged: (v) => setState(() => _userId = v),
                  );
                },
              ),
              const SizedBox(height: 18),
              _LabelChamp(icon: Icons.event_note_outlined, texte: 'Programme'),
              const SizedBox(height: 6),
              programmes.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, _) => Text('Erreur chargement programmes : $err'),
                data: (liste) {
                  if (liste.isEmpty) {
                    return const Text('Aucun programme disponible.');
                  }
                  return DropdownButtonFormField<String>(
                    value: _programmeId,
                    decoration:
                        const InputDecoration(isDense: true, filled: true),
                    items: liste
                        .map((p) => DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                p.type == 'fixe'
                                    ? '${p.nom} · ${libelleJour(p.jourSemaine ?? 0)}'
                                    : '${p.nom} · ${p.date}',
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _programmeId = v),
                  );
                },
              ),
              const SizedBox(height: 18),
              _LabelChamp(icon: Icons.access_time, texte: 'Date et heure'),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final choisie = await showDatePicker(
                          context: context,
                          initialDate: _date,
                          firstDate:
                              DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now(),
                        );
                        if (choisie != null) setState(() => _date = choisie);
                      },
                      icon: const Icon(Icons.calendar_today, size: 16),
                      label: Text(_fmtDate(_date)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final choisie = await showTimePicker(
                            context: context, initialTime: _heure);
                        if (choisie != null) setState(() => _heure = choisie);
                      },
                      icon: const Icon(Icons.schedule, size: 16),
                      label: Text(_fmtHeure(_heure)),
                    ),
                  ),
                ],
              ),
              if (_erreur != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline,
                          size: 16, color: Colors.red.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_erreur!,
                            style: TextStyle(
                                color: Colors.red.shade900, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
              ],
              if (_succes != null) ...[
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline,
                          size: 16, color: Colors.green.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_succes!,
                            style: TextStyle(
                                color: Colors.green.shade900, fontSize: 12.5)),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _chargement ? null : _enregistrer,
                icon: _chargement
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.check),
                label: const Text('Enregistrer la présence'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabelChamp extends StatelessWidget {
  const _LabelChamp({required this.icon, required this.texte});

  final IconData icon;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon,
            size: 15, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(texte,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                )),
      ],
    );
  }
}
