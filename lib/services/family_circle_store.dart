import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../models/emergency_notification.dart';
import 'report_repository.dart';

/// Local state for the Family Circle prototype and the emergency notification
/// bell.
///
/// Everything stays on this device: no backend, no network request and no
/// push notification service is involved.
///
///   * Sample notifications and their read state live in memory, so a fresh
///     launch always starts from the full sample set.
///   * Simulated share decisions are saved in the existing Hive settings box,
///     so a report that was already selected for family sharing is never
///     shared a second time.
class FamilyCircleStore extends ChangeNotifier {
  FamilyCircleStore._();

  static final FamilyCircleStore instance = FamilyCircleStore._();

  static const String _sharedReportsKey = 'family_shared_report_ids';

  final List<EmergencyNotification> _notifications =
      List<EmergencyNotification>.of(EmergencyNotification.samples);

  final Set<String> _readIds = <String>{};
  final Set<String> _sharedIds = <String>{};

  /// Reads the share decisions saved on this device. Call once at startup,
  /// after the Hive boxes are open.
  void init() {
    _sharedIds
      ..clear()
      ..addAll(_storedIdSet(_sharedReportsKey));
  }

  /// Unmodifiable view of the current notifications, newest first.
  List<EmergencyNotification> get notifications =>
      List<EmergencyNotification>.unmodifiable(_notifications);

  /// How many notifications have not been opened yet (the bell badge count).
  int get unreadCount => _notifications.where((n) => !isRead(n.id)).length;

  bool isRead(String notificationId) => _readIds.contains(notificationId);

  /// True once a report has been selected for the simulated family share.
  bool isShared(String reportId) => _sharedIds.contains(reportId);

  /// Marks a single notification as read. Repeated calls do nothing.
  void markRead(String notificationId) {
    if (!_readIds.add(notificationId)) return;
    notifyListeners();
  }

  /// Marks every current notification as read.
  void markAllRead() {
    var changed = false;
    for (final notification in _notifications) {
      changed = _readIds.add(notification.id) || changed;
    }
    if (!changed) return;
    notifyListeners();
  }

  /// Removes all notifications (the sample set returns on the next launch).
  void clearNotifications() {
    if (_notifications.isEmpty) return;
    _notifications.clear();
    notifyListeners();
  }

  /// Simulates sharing an emergency report with the Family Circle.
  ///
  /// Returns true only the first time a given report is shared, so repeated
  /// taps can never create duplicate simulated shares. The report itself is
  /// never sent anywhere; only a local flag is stored.
  Future<bool> shareReport(String reportId) async {
    if (!_sharedIds.add(reportId)) return false;

    await _storeIdSet(_sharedReportsKey, _sharedIds);
    notifyListeners();
    return true;
  }

  Set<String> _storedIdSet(String key) {
    if (!Hive.isBoxOpen(ReportRepository.settingsBoxName)) return <String>{};

    final raw = ReportRepository.settings.get(key);
    if (raw is List) return raw.whereType<String>().toSet();
    return <String>{};
  }

  Future<void> _storeIdSet(String key, Set<String> ids) async {
    if (!Hive.isBoxOpen(ReportRepository.settingsBoxName)) return;

    await ReportRepository.settings.put(key, ids.toList(growable: false));
  }
}
