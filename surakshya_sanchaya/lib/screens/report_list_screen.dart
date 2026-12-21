import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../models/report_record.dart';
import '../services/report_repository.dart';
import '../services/report_sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import 'report_detail_screen.dart';
import 'server_reports_screen.dart';

class ReportsListScreen extends StatelessWidget {
  const ReportsListScreen({super.key});

  static String formatDate(DateTime? dateTime) => formatReportTime(dateTime);

  @override
  Widget build(BuildContext context) {
    final box = ReportRepository.reports;
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.reportsTitle),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: s.serverReportsTooltip,
            icon: const Icon(Icons.cloud_outlined),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ServerReportsScreen(),
                ),
              );
            },
          ),
          const LanguageMenuButton(),
        ],
      ),
      body: ValueListenableBuilder<Box>(
        valueListenable: box.listenable(),
        builder: (context, box, _) {
          final records = ReportRepository.records;

          if (records.isEmpty) {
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
                      child: const Icon(
                        Icons.inbox_outlined,
                        size: 40,
                        color: AppTheme.green,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.noReports,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) {
              final record = records[i];
              return _ReportCard(
                record: record,
                typeLabel: record.type != null
                    ? s.disasterName(record.type!)
                    : record.typeRaw,
                statusLabel: record.status != null
                    ? s.statusName(record.status!)
                    : record.statusRaw,
                syncLabel: s.syncLabel(record.syncStatus),
                onRetry: () => _retryUpload(context, record),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ReportDetailScreen(reportKey: record.key),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _retryUpload(BuildContext context, ReportRecord record) async {
  final s = AppStrings.of(context);
  final status = await ReportSyncService.instance.uploadReport(record.key);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(status == 'synced' ? s.reportSavedSynced : s.reportSavedPending),
    ),
  );
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.record,
    required this.typeLabel,
    required this.statusLabel,
    required this.syncLabel,
    required this.onRetry,
    required this.onTap,
  });

  final ReportRecord record;
  final String typeLabel;
  final String statusLabel;
  final String syncLabel;
  final VoidCallback onRetry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final statusColor = record.isSafe ? AppTheme.green : AppTheme.red;
    final syncColor = record.isSynced
        ? AppTheme.green
        : record.isFailed
            ? AppTheme.red
            : const Color(0xFFB26A00);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            typeLabel,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (!record.isSynced)
                          IconButton(
                            tooltip: AppStrings.of(context).syncRetryTooltip,
                            icon: const Icon(Icons.cloud_upload_outlined, size: 20),
                            onPressed: onRetry,
                          ),
                        const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Pill(label: statusLabel, color: statusColor),
                        _Pill(
                          label: syncLabel,
                          color: syncColor,
                          icon: record.isSynced
                              ? Icons.cloud_done_rounded
                              : record.isFailed
                                  ? Icons.cloud_off_rounded
                                  : Icons.cloud_upload_outlined,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      record.description.isEmpty ? '-' : record.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _Meta(
                          icon: Icons.schedule_rounded,
                          label: formatReportTime(record.createdAt),
                        ),
                        if (record.hasLocation)
                          _Meta(
                            icon: Icons.location_on_outlined,
                            label:
                                '${record.latitude!.toStringAsFixed(4)}, ${record.longitude!.toStringAsFixed(4)}',
                          ),
                        if (record.hasPhotos)
                          _Meta(
                            icon: Icons.photo_outlined,
                            label: '${record.photoIds.length}',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
