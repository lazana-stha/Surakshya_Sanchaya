import 'dart:math';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../models/report_record.dart';

/// Single access point for emergency reports that are stored locally.
///
/// Reports live in a Hive box. Hive writes every change straight to the
/// platform's local storage:
///   * Android, iOS, Windows, macOS, Linux -> files in the app documents dir
///   * Web                                 -> the browser's IndexedDB
///
/// Because of that, reports survive app restarts, browser refreshes, screen
/// navigation and periods with no internet connection. Nothing here ever
/// clears the box, so existing reports are never lost when the app starts.
class ReportRepository {
  ReportRepository._();

  static const String reportsBoxName = 'emergency_reports';
  static const String settingsBoxName = 'user_settings';

  /// Opens the boxes. Safe to call more than once.
  static Future<void> init() async {
    if (!Hive.isBoxOpen(reportsBoxName)) {
      await Hive.openBox(reportsBoxName);
    }
    if (!Hive.isBoxOpen(settingsBoxName)) {
      await Hive.openBox(settingsBoxName);
    }
  }

  /// Raw reports box (already loaded from local storage on startup).
  static Box get reports => Hive.box(reportsBoxName);

  /// Raw settings box.
  static Box get settings => Hive.box(settingsBoxName);

  /// Loads every stored report, newest first.
  ///
  /// Records that are missing or stored in an unexpected shape are skipped
  /// instead of throwing, so one damaged entry can never hide the rest of the
  /// history or crash the list.
  static List<ReportRecord> get records {
    final result = <ReportRecord>[];
    for (final key in reports.keys.toList().reversed) {
      final record = ReportRecord.fromRaw(key, reports.get(key));
      if (record != null) result.add(record);
    }
    return result;
  }

  /// Returns a single report as a safe [ReportRecord], or null when it is
  /// missing or malformed.
  static ReportRecord? record(dynamic key) =>
      ReportRecord.fromRaw(key, reports.get(key));

  /// Returns a report as a plain map, or null if it no longer exists or is
  /// stored in an unexpected shape.
  static Map<String, dynamic>? report(dynamic key) {
    final raw = reports.get(key);
    if (raw is! Map) return null;
    return raw.map<String, dynamic>(
      (dynamic k, dynamic v) => MapEntry('$k', v),
    );
  }

  /// Persists a new report immediately.
  ///
  /// A stable [reportId] is assigned here, before the first upload attempt.
  /// The backend uses it as an idempotency key, so retries of the same local
  /// report update the same server record instead of creating duplicates.
  static Future<dynamic> addReport(Map<String, dynamic> report) {
    final stored = Map<String, dynamic>.from(report);
    stored.putIfAbsent('reportId', () => newReportId());
    stored.putIfAbsent('syncStatus', () => 'pending');
    return reports.add(stored);
  }

  /// Creates a stable id for a locally created report.
  static String newReportId() {
    final suffix = Random().nextInt(0xFFFFFF).toRadixString(16).padLeft(6, '0');
    return 'local-${DateTime.now().microsecondsSinceEpoch}-$suffix';
  }

  /// Updates only the `syncStatus` of a stored report, leaving every other
  /// field untouched. Used after an online submission succeeds or fails.
  static Future<void> setSyncStatus(dynamic key, String syncStatus) async {
    final raw = reports.get(key);
    if (raw is! Map) return;

    final updated = raw.map<String, dynamic>(
      (dynamic k, dynamic v) => MapEntry('$k', v),
    );
    updated['syncStatus'] = syncStatus;
    await reports.put(key, updated);
  }

  /// Local reports that still need an upload attempt.
  static List<ReportRecord> get pendingRecords => records
      .where((record) => record.syncStatus != 'synced')
      .toList(growable: false);

  /// Records a successful or failed upload without touching report content.
  static Future<void> setSyncState(
    dynamic key,
    String syncStatus, {
    String? reportId,
    String? databaseId,
    String? error,
  }) async {
    final raw = reports.get(key);
    if (raw is! Map) return;

    final updated = raw.map<String, dynamic>(
      (dynamic k, dynamic v) => MapEntry('$k', v),
    );
    updated['syncStatus'] = syncStatus;
    if (reportId != null && reportId.isNotEmpty) {
      updated['reportId'] = reportId;
    }
    if (databaseId != null && databaseId.isNotEmpty) {
      updated['databaseId'] = databaseId;
    }
    if (syncStatus == 'synced') {
      updated.remove('lastSyncError');
      updated['syncedAt'] = DateTime.now().toIso8601String();
    } else {
      updated['lastSyncError'] = error ?? '';
    }
    await reports.put(key, updated);
  }

  /// Ensures an older locally stored report has a stable id for idempotent
  /// uploads. Returns the id that should be sent to the backend.
  static Future<String> ensureReportId(dynamic key) async {
    final raw = reports.get(key);
    if (raw is! Map) return '';
    final map = raw.map<String, dynamic>(
      (dynamic k, dynamic v) => MapEntry('$k', v),
    );
    final existing = map['reportId'];
    if (existing is String && existing.trim().isNotEmpty) return existing;

    final generated = 'local-$key-${DateTime.now().microsecondsSinceEpoch}';
    map['reportId'] = generated;
    await reports.put(key, map);
    return generated;
  }

  /// Removes a report from local storage.
  static Future<void> deleteReport(dynamic key) => reports.delete(key);
}
