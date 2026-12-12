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
            icon: const Icon(Icons.refresh_rounded),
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
        icon: Icons.cloud_off_rounded,
        title: s.serverReportsError,
        action: s.retry,
      );
    }

    if (!result.success) {
      return _messageState(
        icon: Icons.cloud_off_rounded,
        title: s.serverReportsError,
        detail: result.error,
        action: s.retry,
      );
    }

    if (result.reports.isEmpty) {
      return _messageState(
        icon: Icons.cloud_queue_rounded,
        title: s.serverReportsEmpty,
        detail: s.serverReportsEmptyHint,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: result.reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final record = result.reports[i];
        final typeLabel = record.type != null
            ? s.disasterName(record.type!)
            : record.typeRaw;
        final statusLabel = record.status != null
            ? s.statusName(record.status!)
            : record.statusRaw;
        final statusColor = record.isSafe ? AppTheme.green : AppTheme.red;

        return Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => _ServerReportDetailScreen(record: record),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(22),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      record.isSafe
                          ? Icons.verified_user_rounded
                          : Icons.emergency_share_rounded,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(typeLabel, style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Pill(label: statusLabel, color: statusColor),
                            _Pill(label: s.syncSynced, color: AppTheme.green, icon: Icons.cloud_done_rounded),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          record.description.isEmpty ? '-' : record.description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          formatReportTime(record.createdAt),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
                ],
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
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: AppTheme.greenSoft,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(icon, size: 40, color: AppTheme.green),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (detail != null) ...[
              const SizedBox(height: 8),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loadReports,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(action),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withAlpha(18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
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
