import 'package:flutter/material.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../models/report_record.dart';
import '../services/reports_api.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/report_details_view.dart';

/// Online report history loaded from the backend through `GET /api/reports`.
///
/// This screen is separate from the saved-reports list on purpose: the local
/// Hive list stays fully offline and unchanged, while this screen shows what
/// the server currently holds. It handles loading, empty, error and success
/// states.
class ServerReportsScreen extends StatefulWidget {
  const ServerReportsScreen({super.key, this.api});

  /// Optional injected client, mainly for tests.
  final ReportsApi? api;

  @override
  State<ServerReportsScreen> createState() => _ServerReportsScreenState();
}

class _ServerReportsScreenState extends State<ServerReportsScreen> {
  late final ReportsApi _api;

  bool _loading = true;
  ReportsFetchResult? _result;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ReportsApi();
    _loadReports();
  }

  @override
  void dispose() {
    if (widget.api == null) _api.close();
    super.dispose();
  }

  Future<void> _loadReports() async {
    if (!_loading) {
      setState(() => _loading = true);
    }

    final result = await _api.fetchReports();
    if (!mounted) return;

    setState(() {
      _result = result;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.serverReportsTitle),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: [
          const LanguageMenuButton(),
          IconButton(
            tooltip: s.retry,
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _loadReports,
          ),
        ],
      ),
      body: _buildBody(s),
    );
  }

  Widget _buildBody(AppStrings s) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text(s.serverReportsLoading),
          ],
        ),
      );
    }

    final result = _result;
    if (result == null) {
      return _messageState(
        icon: Icons.cloud_off,
        title: s.serverReportsError,
        action: s.retry,
      );
    }

    if (!result.success) {
      return _messageState(
        icon: Icons.cloud_off,
        title: s.serverReportsError,
        detail: result.error,
        action: s.retry,
      );
    }

    if (result.reports.isEmpty) {
      return _messageState(
        icon: Icons.cloud_queue,
        title: s.serverReportsEmpty,
        detail: s.serverReportsEmptyHint,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: result.reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final record = result.reports[i];
        final typeLabel = record.type != null
            ? s.disasterName(record.type!)
            : record.typeRaw;
        final statusLabel = record.status != null
            ? s.statusName(record.status!)
            : record.statusRaw;

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor:
                  (record.isSafe ? AppTheme.green : AppTheme.red).withAlpha(28),
              child: Icon(
                record.isSafe
                    ? Icons.shield_rounded
                    : Icons.warning_rounded,
                color: record.isSafe ? AppTheme.green : AppTheme.red,
              ),
            ),
            title: Text(
              '$typeLabel • $statusLabel',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '${formatReportTime(record.createdAt)}'
                '${record.hasPhotos ? '  •  ${record.photoIds.length} photo(s)' : ''}\n'
                '${record.description.isEmpty ? '-' : record.description}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            isThreeLine: true,
            trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _ServerReportDetailScreen(record: record),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _messageState({
    required IconData icon,
    required String title,
    String? detail,
    String? action,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16),
            ),
            if (detail != null) ...[
              const SizedBox(height: 6),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loadReports,
                icon: const Icon(Icons.refresh),
                label: Text(action),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Read-only details for a report that came from the server.
class _ServerReportDetailScreen extends StatelessWidget {
  const _ServerReportDetailScreen({required this.record});

  final ReportRecord record;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.reportDetails),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: const [LanguageMenuButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [ReportDetailsView(record: record)],
      ),
    );
  }
}
