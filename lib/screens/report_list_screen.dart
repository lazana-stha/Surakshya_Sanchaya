import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import 'report_detail_screen.dart';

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
        actions: const [LanguageMenuButton()],
      ),
      body: ValueListenableBuilder<Box>(
        valueListenable: box.listenable(),
        builder: (context, box, _) {
          final records = ReportRepository.records;

          if (records.isEmpty) {
            return Center(
              child: Text(s.noReports, style: const TextStyle(fontSize: 16)),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: records.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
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
                  leading: Icon(
                    record.isSafe
                        ? Icons.shield_rounded
                        : Icons.warning_rounded,
                    color: record.isSafe ? AppTheme.green : Colors.red,
                  ),
                  title: Text('$typeLabel • $statusLabel'),
                  subtitle: Text(
                    '${formatDate(record.createdAt)}'
                    '${record.hasPhotos ? '  •  📷 ${record.photoIds.length}' : ''}\n'
                    '${record.description}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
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
