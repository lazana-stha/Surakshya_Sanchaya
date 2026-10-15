import 'package:flutter_test/flutter_test.dart';
import 'package:surakshya_sanchaya/models/report_record.dart';
import 'package:surakshya_sanchaya/models/report_types.dart';

void main() {
  group('ReportRecord.fromRaw', () {
    test('reads a well-formed report', () {
      final record = ReportRecord.fromRaw('k1', {
        'type': 'flood',
        'status': 'safe',
        'name': 'A',
        'description': 'B',
        'latitude': 27.7,
        'longitude': 85.3,
        'photoPaths': ['p1', 'p2'],
        'createdAt': '2026-01-01T00:00:00.000',
        'syncStatus': 'synced',
      });

      expect(record, isNotNull);
      expect(record!.key, 'k1');
      expect(record.type, DisasterType.flood);
      expect(record.status, ReportStatus.safe);
      expect(record.name, 'A');
      expect(record.description, 'B');
      expect(record.hasLocation, isTrue);
      expect(record.hasPhotos, isTrue);
      expect(record.photoIds, ['p1', 'p2']);
      expect(record.createdAt, DateTime.parse('2026-01-01T00:00:00.000'));
      expect(record.isSynced, isTrue);
      expect(record.isSafe, isTrue);
    });

    test('still understands legacy Nepali labels', () {
      final record = ReportRecord.fromRaw(1, {
        'type': 'भूकम्प',
        'status': 'सुरक्षित',
      });

      expect(record!.type, DisasterType.earthquake);
      expect(record.status, ReportStatus.safe);
    });

    test('returns null when the stored value is not a map', () {
      expect(ReportRecord.fromRaw(1, null), isNull);
      expect(ReportRecord.fromRaw(1, 'not a map'), isNull);
      expect(ReportRecord.fromRaw(1, 42), isNull);
    });

    test('tolerates missing fields and wrong types', () {
      final record = ReportRecord.fromRaw(1, {
        'type': 123,
        'photoPaths': 'oops',
        'latitude': 'not a number',
        'createdAt': 'bad-date',
      });

      expect(record, isNotNull);
      expect(record!.type, isNull);
      expect(record.typeRaw, '');
      expect(record.photoIds, isEmpty);
      expect(record.hasLocation, isFalse);
      expect(record.createdAt, isNull);
      expect(record.syncStatus, 'pending');
    });
  });
}
