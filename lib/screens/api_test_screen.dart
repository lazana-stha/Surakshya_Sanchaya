import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../l10n/app_strings.dart';
import '../services/reports_api.dart';

/// A small, clearly-marked screen that proves the app can reach the backend.
///
/// It sends a single fictional report to `POST /api/reports` and shows the
/// server's answer. There is no background sync or retry here on purpose; this
/// is only the first connection check.
class ApiTestScreen extends StatefulWidget {
  const ApiTestScreen({super.key});

  @override
  State<ApiTestScreen> createState() => _ApiTestScreenState();
}

class _ApiTestScreenState extends State<ApiTestScreen> {
  final ReportsApi _api = ReportsApi();

  /// A fixed id so repeated taps update the same test report instead of
  /// filling the development database with copies.
  static const String _testReportId = 'flutter-connection-test';

  bool _sending = false;
  ReportSubmissionResult? _result;

  Future<void> _sendTestReport() async {
    setState(() {
      _sending = true;
      _result = null;
    });

    final result = await _api.submitReport({
      'reportId': _testReportId,
      'type': 'flood',
      'status': 'safe',
      'name': 'Flutter test',
      'description': 'Fictional report sent from the Flutter connection test.',
      'createdAt': DateTime.now().toIso8601String(),
    });

    if (!mounted) return;

    setState(() {
      _sending = false;
      _result = result;
    });
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(s.apiTestTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s.apiTestIntro),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  '${s.apiTestBaseUrlLabel}: ',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Expanded(
                  child: SelectableText(ApiConfig.baseUrl),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _sending ? null : _sendTestReport,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(_sending ? s.apiTestSending : s.apiTestSend),
            ),
            const SizedBox(height: 16),
            if (_result != null) _resultCard(s, _result!),
            const SizedBox(height: 16),
            Text(
              s.apiTestFictionalNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultCard(AppStrings s, ReportSubmissionResult result) {
    if (result.success) {
      return _card(
        Colors.green,
        Icons.check_circle_outline,
        s.apiTestAccepted(result.reportId ?? '-'),
      );
    }

    if (result.wasRejected) {
      return _card(
        Colors.orange,
        Icons.error_outline,
        s.apiTestRejected(result.statusCode!, result.error ?? ''),
      );
    }

    return _card(
      Colors.red,
      Icons.cloud_off,
      s.apiTestFailed(result.error ?? ''),
    );
  }

  Widget _card(Color color, IconData icon, String message) {
    return Card(
      color: color.withAlpha(30),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
