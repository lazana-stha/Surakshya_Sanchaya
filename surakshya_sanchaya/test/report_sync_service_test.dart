import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:surakshya_sanchaya/services/report_repository.dart';
import 'package:surakshya_sanchaya/services/report_sync_service.dart';
import 'package:surakshya_sanchaya/services/reports_api.dart';

Map<String, dynamic> _report(String name) => <String, dynamic>{
  'type': 'flood',
  'status': 'emergency',
  'name': name,
  'description': 'Test report',
  'latitude': 27.7,
  'longitude': 85.3,
  'photoPaths': <String>['photo_1'],
  'createdAt': '2026-01-01T00:00:00.000Z',
  'syncStatus': 'pending',
};

void main() {
  late Directory tempDir;
  late List<String> acceptedIds;
  late bool serverAvailable;
  late MockClient client;
  late ReportsApi api;
  late ReportSyncService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('surakshya_sync');
    Hive.init(tempDir.path);
    await ReportRepository.init();

    acceptedIds = <String>[];
    serverAvailable = true;
    client = MockClient((request) async {
      if (!serverAvailable) throw const SocketException('No route to host');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['name'] == 'Rejected') {
        return http.Response(
          jsonEncode(<String, dynamic>{'error': 'Invalid report'}),
          400,
        );
      }
      acceptedIds.add(body['reportId'] as String);
      return http.Response(
        jsonEncode(<String, dynamic>{
          'reportId': body['reportId'],
          '_id': 'db_${acceptedIds.length}',
        }),
        201,
      );
    });
    api = ReportsApi(client: client, baseUrl: 'http://localhost:3000');
    service = ReportSyncService(
      api: api,
      retryInterval: const Duration(milliseconds: 10),
    );
  });

  tearDown(() async {
    api.close();
    await Hive.deleteFromDisk();
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test('local report uploads once and stays in Hive when synced', () async {
    final key = await ReportRepository.addReport(_report('Online'));
    final reportId = ReportRepository.report(key)!['reportId'] as String;

    expect(await service.uploadReport(key), 'synced');
    expect(ReportRepository.record(key)!.isSynced, isTrue);
    expect(ReportRepository.reports.length, 1);
    expect(acceptedIds, <String>[reportId]);

    expect(await service.uploadReport(key), 'synced');
    expect(acceptedIds, hasLength(1));
  });

  test('offline report stays pending and uploads with the same id on retry', () async {
    serverAvailable = false;
    final key = await ReportRepository.addReport(_report('Offline'));
    final reportId = ReportRepository.report(key)!['reportId'] as String;

    expect(await service.uploadReport(key), 'pending');
    expect(ReportRepository.record(key)!.syncStatus, 'pending');
    expect(ReportRepository.reports.length, 1);
    expect(acceptedIds, isEmpty);

    serverAvailable = true;
    expect(await service.syncPendingReports(), 1);
    expect(ReportRepository.record(key)!.isSynced, isTrue);
    expect(acceptedIds, <String>[reportId]);

    await service.syncPendingReports();
    expect(acceptedIds, hasLength(1));
  });

  test('one rejected report does not block another pending report', () async {
    final rejected = await ReportRepository.addReport(_report('Rejected'));
    final valid = await ReportRepository.addReport(_report('Valid'));

    expect(await service.syncPendingReports(), 1);
    expect(ReportRepository.record(rejected)!.syncStatus, 'failed');
    expect(ReportRepository.record(valid)!.isSynced, isTrue);
    expect(ReportRepository.reports.length, 2);
    expect(acceptedIds, hasLength(1));
  });
}
