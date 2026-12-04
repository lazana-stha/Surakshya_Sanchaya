import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../services/report_repository.dart';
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
                    Icon(
                      Icons.inbox_outlined,
                      size: 64,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.noReports,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) {
              final record = records[i];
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
                    backgroundColor: (record.isSafe ? AppTheme.green : AppTheme.red)
                        .withAlpha(28),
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
                      '${formatDate(record.createdAt)}'
                      '${record.hasPhotos ? '  •  ${record.photoIds.length} photo(s)' : ''}\n'
                      '${record.description.isEmpty ? '-' : record.description}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  isThreeLine: true,
                  trailing: Icon(
                    record.isSynced
                        ? Icons.cloud_done
                        : Icons.cloud_upload_outlined,
                    color: record.isSynced ? Colors.green : Colors.orange,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReportDetailScreen(reportKey: record.key),
                    ),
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
