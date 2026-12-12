import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:surakshya_sanchaya/l10n/app_strings.dart';
import 'package:surakshya_sanchaya/models/report_types.dart';
import 'package:surakshya_sanchaya/services/locale_controller.dart';
import 'package:surakshya_sanchaya/services/report_repository.dart';

void main() {
  group('AppStrings', () {
    test('is Nepali by default and can render English', () {
      const ne = AppStrings(true);
      const en = AppStrings(false);

      expect(ne.appTitle, 'सुरक्षा सञ्चय');
      expect(en.appTitle, 'Surakshya Sanchaya');

      expect(ne.disasterName(DisasterType.landslide), 'पहिरो');
      expect(en.disasterName(DisasterType.landslide), 'Landslide');

      expect(ne.statusName(ReportStatus.safe), 'सुरक्षित');
      expect(en.statusName(ReportStatus.safe), 'Safe');
    });
  });

  group('stored report values', () {
    test('reads the new language-independent codes', () {
      expect(DisasterType.fromStored('flood'), DisasterType.flood);
      expect(ReportStatus.fromStored('emergency'), ReportStatus.emergency);
    });

    test('still reads the legacy Nepali labels', () {
      expect(DisasterType.fromStored('भूकम्प'), DisasterType.earthquake);
      expect(ReportStatus.fromStored('सुरक्षित'), ReportStatus.safe);
    });
  });

  group('LocaleController', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('surakshya_l10n');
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

    test('remembers the chosen language across restarts', () async {
      LocaleController.instance.init();
      expect(LocaleController.instance.languageCode, 'ne');

      await LocaleController.instance.setLanguage('en');
      expect(LocaleController.instance.languageCode, 'en');
      expect(ReportRepository.settings.get('language'), 'en');

      // Simulate a restart: the controller reloads from storage.
      LocaleController.instance.init();
      expect(LocaleController.instance.languageCode, 'en');
    });
  });
}
