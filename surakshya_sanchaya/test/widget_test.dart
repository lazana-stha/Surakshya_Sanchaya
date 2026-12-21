import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:surakshya_sanchaya/l10n/app_strings.dart';
import 'package:surakshya_sanchaya/screens/disaster_screen.dart';
import 'package:surakshya_sanchaya/screens/login_screen.dart';
import 'package:surakshya_sanchaya/services/report_repository.dart';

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
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('surakshya_widget');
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

  testWidgets('login screen renders both editable fields', (tester) async {
    await tester.pumpWidget(_withLocalizations(const LoginScreen()));

    expect(find.byType(TextFormField), findsNWidgets(2));
    expect(find.text('लग इन गर्नुहोस्'), findsOneWidget);
  });

  testWidgets('dashboard keeps emergency actions ahead of Family Circle', (
    tester,
  ) async {
    await tester.pumpWidget(_withLocalizations(const DisasterScreen()));

    expect(find.text('आपत्कालीन रिपोर्ट'), findsOneWidget);
    expect(find.text('म सुरक्षित छु'), findsOneWidget);
    expect(find.text('विपद् कोटिहरू'), findsOneWidget);
    expect(find.text('हालका रिपोर्टहरू'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -900));
    await tester.pump();
    expect(find.text('पारिवारिक चक्र'), findsNWidgets(2));
  });
}
