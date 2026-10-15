import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../screens/notifications_screen.dart';
import '../services/family_circle_store.dart';
import '../theme/app_theme.dart';

/// The emergency notification bell shown in the main header, next to the app
/// name and logo.
///
/// A red badge shows how many emergency notifications have not been read yet.
/// Tapping the bell opens the notification screen and the badge updates as
/// soon as notifications are marked as read.
class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return ListenableBuilder(
      listenable: FamilyCircleStore.instance,
      builder: (context, _) {
        final unread = FamilyCircleStore.instance.unreadCount;

        return IconButton(
          tooltip: unread > 0
              ? s.unreadNotifications(unread)
              : s.notificationsTooltip,
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
          },
          icon: Badge(
            isLabelVisible: unread > 0,
            label: Text(unread > 9 ? '9+' : '$unread'),
            backgroundColor: AppTheme.red,
            textColor: Colors.white,
            child: const Icon(Icons.notifications_outlined),
          ),
        );
      },
    );
  }
}
