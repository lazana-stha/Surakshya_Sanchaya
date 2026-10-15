import 'family_circle_report.dart';

/// One emergency-related notification shown behind the header bell.
///
/// Notifications in this prototype are sample data only. Every notification
/// points at a sample [FamilyCircleReport], so tapping it opens that
/// emergency report's details. Ordinary social or family chat messages are
/// never shown here.
class EmergencyNotification {
  const EmergencyNotification({
    required this.id,
    required this.reportId,
    required this.createdAt,
  });

  /// Stable id used for the read / unread state.
  final String id;

  /// Id of the emergency report this notification refers to.
  final String reportId;

  /// When the emergency event happened (sample data, relative to app start).
  final DateTime createdAt;

  /// The sample notifications, newest first.
  static final List<EmergencyNotification> samples = <EmergencyNotification>[
    EmergencyNotification(
      id: 'notif_flood',
      reportId: 'family_sample_flood',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    EmergencyNotification(
      id: 'notif_landslide',
      reportId: 'family_sample_landslide',
      createdAt: DateTime.now().subtract(const Duration(hours: 9)),
    ),
    EmergencyNotification(
      id: 'notif_earthquake',
      reportId: 'family_sample_earthquake',
      createdAt: DateTime.now().subtract(const Duration(days: 1, hours: 2)),
    ),
    EmergencyNotification(
      id: 'notif_fire',
      reportId: 'family_sample_fire',
      createdAt: DateTime.now().subtract(const Duration(days: 3, hours: 1)),
    ),
  ];
}
