import 'package:hive_ce_flutter/hive_ce_flutter.dart';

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

  /// Report keys, newest first. Used by the report list screen.
  static List<dynamic> get keysNewestFirst =>
      reports.keys.toList().reversed.toList();

  /// Returns a report as a plain map, or null if it no longer exists.
  static Map<String, dynamic>? report(dynamic key) {
    final raw = reports.get(key);
    if (raw == null) return null;
    return Map<String, dynamic>.from(raw as Map);
  }

  /// Persists a new report immediately.
  static Future<dynamic> addReport(Map<String, dynamic> report) =>
      reports.add(report);

  /// Removes a report from local storage.
  static Future<void> deleteReport(dynamic key) => reports.delete(key);
}
