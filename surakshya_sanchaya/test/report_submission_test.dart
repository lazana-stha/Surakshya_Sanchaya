import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:surakshya_sanchaya/l10n/app_strings.dart';
import 'package:surakshya_sanchaya/models/report_types.dart';
import 'package:surakshya_sanchaya/screens/report_screen.dart';
import 'package:surakshya_sanchaya/services/report_repository.dart';
import 'package:surakshya_sanchaya/services/report_sync_service.dart';
import 'package:surakshya_sanchaya/services/reports_api.dart';

Widget _withLocalizations(Widget child) {
  return MaterialApp(
    locale: const Locale('ne'),
    supportedLocales: const [Locale('ne'), Locale('en')],
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: child,
  );
}

void main() {
  LiveTestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late List<String> acceptedIds;
  late bool serverAvailable;
  late MockClient client;
  late ReportsApi api;
  late ReportSyncService service;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('surakshya_submit');
    Hive.init(tempDir.path);
    await ReportRepository.init();

    acceptedIds = <String>[];
    serverAvailable = false;
    client = MockClient((request) async {
      if (!serverAvailable) throw const SocketException('No route to host');
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      acceptedIds.add(body['reportId'] as String);
      return http.Response(
        jsonEncode(<String, dynamic>{'reportId': body['reportId'], '_id': 'db_1'}),
        201,
      );
    });
    api = ReportsApi(client: client, baseUrl: 'http://localhost:3000');
    service = ReportSyncService(api: api);
  });

  tearDown(() async {
    api.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  testWidgets('emergency report submits offline with no Family Circle', (
    tester,
  ) async {
    await tester.pumpWidget(
      _withLocalizations(
        ReportScreen(
          disaster: DisasterType.flood,
          status: ReportStatus.emergency,
          syncService: service,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    if (find.text('पछि').evaluate().isNotEmpty) {
      await tester.tap(find.text('पछि'));
      await tester.pump();
    }

    expect(ReportRepository.reports.isEmpty, isTrue);

    await tester.tap(find.byType(TextFormField).at(0));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField).at(0), 'Test Reporter');
    await tester.pump();
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField).at(0)).controller!.text,
      'Test Reporter',
    );
    await tester.scrollUntilVisible(
      find.text('रिपोर्ट पठाउनुहोस्'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('रिपोर्ट पठाउनुहोस्'));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump();
    }

    expect(ReportRepository.reports.length, 1);
    final record = ReportRepository.records.single;
    expect(record.typeRaw, 'flood');
    expect(record.statusRaw, 'emergency');
    expect(record.name, 'Test Reporter');
    expect(record.syncStatus, 'pending');
    expect(record.reportId, isNotEmpty);
    expect(acceptedIds, isEmpty);
    expect(find.textContaining('सुरक्षित भयो'), findsWidgets);
    expect(ReportRepository.reports.length, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await Hive.close();
  });
}
