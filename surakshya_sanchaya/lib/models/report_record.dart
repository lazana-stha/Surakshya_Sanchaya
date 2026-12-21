import 'report_types.dart';

/// A safe, read-only view of one emergency report stored locally.
///
/// Reports are written as plain maps in Hive. Older reports (and any record
/// that has been partially corrupted) may be missing fields or hold them with
/// an unexpected type. This wrapper reads the raw map defensively, so a single
/// bad record can never crash a screen that lists or shows reports.
class ReportRecord {
  const ReportRecord({
    required this.key,
    required this.type,
    required this.status,
    required this.typeRaw,
    required this.statusRaw,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.photoIds,
    required this.syncStatus,
    this.reportId = '',
  });

  /// The Hive key of the underlying record (used for detail navigation and
  /// deletion).
  final dynamic key;

  final DisasterType? type;
  final ReportStatus? status;

  /// The stored value, kept so an unknown disaster/status still displays.
  final String typeRaw;
  final String statusRaw;

  final String name;
  final String description;
  final double? latitude;
  final double? longitude;
  final DateTime? createdAt;
  final List<String> photoIds;
  final String syncStatus;

  /// Stable client id used as the backend idempotency key for uploads.
  final String reportId;

  bool get isSynced => syncStatus == 'synced';
  bool get isFailed => syncStatus == 'failed';
  bool get needsUpload => !isSynced;
  bool get isSafe => status == ReportStatus.safe;
  bool get hasLocation => latitude != null && longitude != null;
  bool get hasPhotos => photoIds.isNotEmpty;

  /// Builds a record from a raw Hive value, returning null when the value is
  /// missing or is not a usable map.
  static ReportRecord? fromRaw(dynamic key, Object? raw) {
    if (raw is! Map) return null;

    final map = <String, dynamic>{};
    raw.forEach((dynamic k, dynamic v) {
      if (k is String) map[k] = v;
    });

    return ReportRecord(
      key: key,
      type: DisasterType.fromStored(_string(map['type'])),
      status: ReportStatus.fromStored(_string(map['status'])),
      typeRaw: _string(map['type']) ?? '',
      statusRaw: _string(map['status']) ?? '',
      name: _string(map['name']) ?? '',
      description: _string(map['description']) ?? '',
      latitude: _double(map['latitude']),
      longitude: _double(map['longitude']),
      createdAt: DateTime.tryParse(_string(map['createdAt']) ?? ''),
      photoIds: _stringList(map['photoPaths']),
      syncStatus: _string(map['syncStatus']) ?? 'pending',
      reportId: _string(map['reportId']) ?? '',
    );
  }

  static String? _string(Object? value) => value is String ? value : null;

  static double? _double(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static List<String> _stringList(Object? value) {
    if (value is List) {
      return value.whereType<String>().toList(growable: false);
    }
    return const <String>[];
  }
}
