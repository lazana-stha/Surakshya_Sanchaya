import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:surakshya_sanchaya/services/report_repository.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('surakshya_repo');
    Hive.init(tempDir.path);
    await ReportRepository.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('records loads well-formed reports newest first', () async {
    await ReportRepository.addReport({'type': 'flood', 'status': 'safe'});
    await ReportRepository.addReport({'type': 'fire', 'status': 'emergency'});

    final records = ReportRepository.records;
    expect(records, hasLength(2));
    expect(records.first.typeRaw, 'fire');
  });

  test('records skips malformed entries instead of throwing', () async {
    await ReportRepository.addReport({'type': 'flood', 'status': 'safe'});
    await ReportRepository.reports.put('broken', 'not a map');
    await ReportRepository.reports.put('numberish', 42);

    final records = ReportRepository.records;
    expect(records, hasLength(1));
    expect(records.single.typeRaw, 'flood');
  });

  test('report() returns null for a malformed entry', () async {
    await ReportRepository.reports.put('broken', 7);
    expect(ReportRepository.report('broken'), isNull);
    expect(ReportRepository.record('broken'), isNull);
  });
}
