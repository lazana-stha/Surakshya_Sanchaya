import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:surakshya_sanchaya/services/report_repository.dart';

/// Proves that reports are written to local storage and are still there after
/// the storage is closed and reopened (i.e. after an app restart / browser
/// refresh).
void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('surakshya_test');
    Hive.init(tempDir.path);
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('a saved report survives closing and reopening storage', () async {
    await ReportRepository.init();

    await ReportRepository.addReport({
      'type': 'पहिरो',
      'status': 'सुरक्षित',
      'name': 'Test User',
      'description': 'desc',
      'latitude': 27.7,
      'longitude': 85.3,
      'photoPaths': ['photo_1'],
      'createdAt': '2026-01-01T00:00:00.000',
      'syncStatus': 'pending',
    });

    expect(ReportRepository.reports.length, 1);

    // Simulate a full app restart: drop every box from memory, then reload
    // them from local storage.
    await Hive.close();
    await ReportRepository.init();

    expect(ReportRepository.reports.length, 1);

    final saved = ReportRepository.report(ReportRepository.reports.keys.first)!;
    expect(saved['type'], 'पहिरो');
    expect(saved['status'], 'सुरक्षित');
    expect(saved['latitude'], 27.7);
    expect(saved['longitude'], 85.3);
    expect(saved['photoPaths'], ['photo_1']);
    expect(saved['syncStatus'], 'pending');
  });
}
