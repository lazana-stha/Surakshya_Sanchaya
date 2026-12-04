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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: (record.isSafe ? AppTheme.green : AppTheme.red)
              .withAlpha(28),
          child: Icon(
            record.isSafe ? Icons.shield_rounded : Icons.warning_rounded,
            color: record.isSafe ? AppTheme.green : AppTheme.red,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                '$typeLabel • $statusLabel',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: unread ? AppTheme.greenDark : null,
                ),
              ),
            ),
            if (unread)
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppTheme.red,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 6),
              Text(
                formatReportTime(notification.createdAt),
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
        onTap: onTap,
      ),
    );
  }
}
