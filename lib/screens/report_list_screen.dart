import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../l10n/app_strings.dart';
import '../models/report_types.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import 'report_detail_screen.dart';

class ReportsListScreen extends StatelessWidget {
  const ReportsListScreen({super.key});

  static String formatDate(String? iso) {
    final d = DateTime.tryParse(iso ?? '')?.toLocal();
    if (d == null) return '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)}  ${two(d.hour)}:${two(d.minute)}';
  }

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
          final keys = ReportRepository.keysNewestFirst;

          if (keys.isEmpty) {
            return Center(
              child: Text(s.noReports, style: const TextStyle(fontSize: 16)),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: keys.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final key = keys[i];
              final report = ReportRepository.report(key)!;

              final type = DisasterType.fromStored(report['type'] as String?);
              final status =
                  ReportStatus.fromStored(report['status'] as String?);

              final typeLabel =
                  type != null ? s.disasterName(type) : '${report['type'] ?? ''}';
              final statusLabel = status != null
                  ? s.statusName(status)
                  : '${report['status'] ?? ''}';
              final isSafe = status == ReportStatus.safe;

              final photoCount = (report['photoPaths'] as List?)?.length ?? 0;
              final synced = report['syncStatus'] == 'synced';

              return Card(
                child: ListTile(
                  leading: Icon(
                    isSafe ? Icons.shield_rounded : Icons.warning_rounded,
                    color: isSafe ? AppTheme.green : Colors.red,
                  ),
                  title: Text('$typeLabel • $statusLabel'),
                  subtitle: Text(
                    '${formatDate(report['createdAt'] as String?)}'
                    '${photoCount > 0 ? '  •  📷 $photoCount' : ''}\n'
                    '${report['description'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  isThreeLine: true,
                  trailing: Icon(
                    synced ? Icons.cloud_done : Icons.cloud_upload_outlined,
                    color: synced ? Colors.green : Colors.orange,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReportDetailScreen(reportKey: key),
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
