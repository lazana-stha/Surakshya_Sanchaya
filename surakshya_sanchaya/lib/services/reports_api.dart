import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/report_record.dart';

/// Outcome of sending one report to the backend.
class ReportSubmissionResult {
  const ReportSubmissionResult({
    required this.success,
    this.statusCode,
    this.reportId,
    this.databaseId,
    this.error,
  });

  final bool success;

  /// The HTTP status the server answered with, when it answered at all.
  final int? statusCode;

  /// The id the server recognised or generated for the report.
  final String? reportId;

  /// MongoDB's `_id` of the stored report.
  final String? databaseId;

  /// A human-readable reason when the report was not accepted.
  final String? error;

  /// True when the server replied but refused the report (e.g. validation).
  bool get wasRejected => !success && statusCode != null;
}

/// Outcome of loading reports from the backend.
class ReportsFetchResult {
  const ReportsFetchResult({
    required this.success,
    this.reports = const <ReportRecord>[],
    this.statusCode,
    this.error,
  });

  final bool success;
  final List<ReportRecord> reports;
  final int? statusCode;
  final String? error;

  /// True when the server replied but refused the request.
  bool get wasRejected => !success && statusCode != null;
}

/// Sends reports to, and reads reports from, the backend API.
///
/// Kept separate from the screens and from Hive on purpose: storage never
/// depends on the network, and the network never touches the storage format.
/// The payload keeps the same field names the app already writes to Hive (for
/// example `type`).
class ReportsApi {
  ReportsApi({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const Duration timeout = Duration(seconds: 15);

  Uri get _endpoint => Uri.parse('$_baseUrl/api/reports');

  Future<ReportSubmissionResult> submitReport(
    Map<String, dynamic> report,
  ) async {
    try {
      final response = await _client
          .post(
            _endpoint,
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(report),
          )
          .timeout(timeout);

      final body = _decode(response.body);

      if (response.statusCode == 201) {
        return ReportSubmissionResult(
          success: true,
          statusCode: response.statusCode,
          reportId: body?['reportId']?.toString(),
          databaseId: body?['_id']?.toString(),
        );
      }

      return ReportSubmissionResult(
        success: false,
        statusCode: response.statusCode,
        error:
            _errorMessage(body) ?? 'Server returned ${response.statusCode}.',
      );
    } on TimeoutException {
      return const ReportSubmissionResult(
        success: false,
        error: 'The server did not answer in time.',
      );
    } catch (error) {
      return ReportSubmissionResult(success: false, error: '$error');
    }
  }

  /// Loads every report stored in MongoDB through `GET /api/reports`.
  ///
  /// Reports are parsed into the same [ReportRecord] used by the local list, so
  /// the rest of the UI can render them without knowing where they came from.
  Future<ReportsFetchResult> fetchReports() async {
    try {
      final response = await _client.get(_endpoint).timeout(timeout);

      if (response.statusCode == 200) {
        final decoded = _decodeList(response.body);
        if (decoded == null) {
          return const ReportsFetchResult(
            success: false,
            error: 'The server response could not be read.',
          );
        }

        final records = <ReportRecord>[];
        for (var i = 0; i < decoded.length; i++) {
          final item = decoded[i];
          if (item is! Map) continue;

          final raw = <String, dynamic>{};
          item.forEach((dynamic key, dynamic value) {
            if (key is String) raw[key] = value;
          });

          // A report that came back from the server is, by definition, synced.
          raw['syncStatus'] = 'synced';

          final record = ReportRecord.fromRaw(raw['_id'] ?? 'server_$i', raw);
          if (record != null) records.add(record);
        }

        return ReportsFetchResult(
          success: true,
          statusCode: response.statusCode,
          reports: records,
        );
      }

      final body = _decode(response.body);
      return ReportsFetchResult(
        success: false,
        statusCode: response.statusCode,
        error:
            _errorMessage(body) ?? 'Server returned ${response.statusCode}.',
      );
    } on TimeoutException {
      return const ReportsFetchResult(
        success: false,
        error: 'The server did not answer in time.',
      );
    } catch (error) {
      return ReportsFetchResult(success: false, error: '$error');
    }
  }

  void close() => _client.close();

  static Map<String, dynamic>? _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static List<dynamic>? _decodeList(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is List ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static String? _errorMessage(Map<String, dynamic>? body) {
    if (body == null) return null;

    final details = body['details'];
    if (details is List && details.isNotEmpty) {
      return details.map((detail) => '$detail').join(' ');
    }

    final error = body['error'];
    return error is String ? error : null;
  }
}
