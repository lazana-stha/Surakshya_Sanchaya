import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/emergency_notification.dart';
import '../models/family_circle_report.dart';
import '../services/family_circle_store.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import 'emergency_report_details_screen.dart';
import '../formats/report_time.dart';

/// Lists the emergency notifications behind the header bell.
///
/// Every entry points at an emergency report: tapping one marks it as read
/// (which lowers the header badge) and opens that report's details. The screen
/// shows an empty state once all notifications have been cleared.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  void _open(
    BuildContext context,
    FamilyCircleStore store,
    EmergencyNotification notification,
    FamilyCircleReport report,
  ) {
    store.markRead(notification.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EmergencyReportDetailsScreen(report: report),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final store = FamilyCircleStore.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.notificationsTitle),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: [
          const LanguageMenuButton(),
          ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              if (store.notifications.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: s.markAllRead,
                icon: const Icon(Icons.done_all),
                onPressed: store.markAllRead,
              );
            },
          ),
          ListenableBuilder(
            listenable: store,
            builder: (context, _) {
              if (store.notifications.isEmpty) {
                return const SizedBox.shrink();
              }
              return IconButton(
                tooltip: s.clearNotifications,
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: store.clearNotifications,
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items =
              <
                ({
                  EmergencyNotification notification,
                  FamilyCircleReport report,
                })
              >[];
          for (final notification in store.notifications) {
            final report = FamilyCircleReport.byId(notification.reportId);
            if (report != null) {
              items.add((notification: notification, report: report));
            }
          }

          if (items.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.notificationsEmpty,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.notificationsEmptyHint,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _SampleNoteBanner(text: s.notificationsSampleNote),
              const SizedBox(height: 10),
              for (final item in items) ...[
                _NotificationTile(
                  notification: item.notification,
                  report: item.report,
                  unread: !store.isRead(item.notification.id),
                  onTap: () =>
                      _open(context, store, item.notification, item.report),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Amber note that makes it clear the list contains sample notifications.
class _SampleNoteBanner extends StatelessWidget {
  const _SampleNoteBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.amber.shade400),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, size: 18, color: Colors.amber.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade800),
            ),
          ),
        ],
      ),
    );
  }
}

/// One emergency notification: type, short summary and timestamp.
class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.report,
    required this.unread,
    required this.onTap,
  });

  final EmergencyNotification notification;
  final FamilyCircleReport report;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final record = report.toRecord(s.isNe);

    final typeLabel = record.type != null
        ? s.disasterName(record.type!)
        : record.typeRaw;
    final statusLabel = record.status != null
        ? s.statusName(record.status!)
        : record.statusRaw;

    return Card(
      margin: EdgeInsets.zero,
      color: unread ? AppTheme.green.withAlpha(18) : null,
      child: ListTile(
        leading: Icon(
          record.isSafe ? Icons.shield_rounded : Icons.warning_rounded,
          color: record.isSafe ? AppTheme.green : Colors.red,
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '$typeLabel • $statusLabel',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: unread ? AppTheme.green : null,
                ),
              ),
            ),
            if (unread)
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              record.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Text(
              formatReportTime(notification.createdAt),
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
        onTap: onTap,
      ),
    );
  }
}
