import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_fr.dart';
import '../data/app_notification.dart';
import '../domain/notifications_providers.dart';

(IconData, MaterialColor) _infosType(String type) {
  if (type.contains('absence'))
    return (Icons.event_busy_outlined, Colors.amber);
  if (type.contains('permission'))
    return (Icons.assignment_outlined, Colors.indigo);
  if (type.contains('valide'))
    return (Icons.check_circle_outline, Colors.green);
  if (type.contains('refuse') || type.contains('rejet'))
    return (Icons.cancel_outlined, Colors.red);
  return (Icons.notifications_outlined, Colors.blueGrey);
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(mesNotificationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: notifications.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erreur : $err')),
        data: (liste) {
          if (liste.isEmpty) {
            return const Center(
                child: Text('Aucune notification pour le moment.'));
          }

          final nonLues = liste.where((n) => !n.lu).length;

          return ListView(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
            children: [
              if (nonLues > 0) ...[
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withOpacity(0.4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.mark_email_unread_outlined,
                          size: 16,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(width: 6),
                      Text('$nonLues non lue(s)',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.primary)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              for (final notif in liste)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CarteNotification(
                    notification: notif,
                    onTap: notif.lu
                        ? null
                        : () async {
                            try {
                              await ref
                                  .read(notificationsRepositoryProvider)
                                  .marquerLue(notif.id);
                              ref.invalidate(mesNotificationsProvider);
                            } catch (e) {
                              debugPrint('Erreur marquer notification lue: $e');
                            }
                          },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CarteNotification extends StatelessWidget {
  const _CarteNotification({required this.notification, this.onTap});

  final AppNotification notification;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (icone, couleur) = _infosType(notification.type);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: notification.lu
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context)
                  .colorScheme
                  .primaryContainer
                  .withOpacity(0.25),
          border: Border.all(
            color: notification.lu
                ? Theme.of(context).colorScheme.outlineVariant
                : couleur.shade200,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                  color: couleur.shade50,
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icone, size: 18, color: couleur.shade700),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(notification.titre,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                      if (!notification.lu)
                        Container(
                          width: 8,
                          height: 8,
                          margin: const EdgeInsets.only(left: 6, top: 2),
                          decoration: BoxDecoration(
                              color: couleur.shade600, shape: BoxShape.circle),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(notification.message,
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Text(
                    '${formatDateFr(notification.createdAt)} · ${formatHeure(notification.createdAt)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                        fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
