import 'package:flutter/material.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../services/report_repository.dart';
import '../theme/app_theme.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('सुरक्षित रिपोर्टहरू'),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
      ),
      body: ValueListenableBuilder<Box>(
        valueListenable: box.listenable(),
        builder: (context, box, _) {
          final keys = ReportRepository.keysNewestFirst; // newest first

          if (keys.isEmpty) {
            return const Center(
              child: Text(
                'अहिलेसम्म कुनै रिपोर्ट छैन।',
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: keys.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final key = keys[i];
              final report = Map<String, dynamic>.from(box.get(key) as Map);
              final photoCount = (report['photoPaths'] as List?)?.length ?? 0;
              final synced = report['syncStatus'] == 'synced';

              return Card(
                child: ListTile(
                  leading: Icon(
                    report['status'] == 'सुरक्षित'
                        ? Icons.shield_rounded
                        : Icons.warning_rounded,
                    color: report['status'] == 'सुरक्षित'
                        ? AppTheme.green
                        : Colors.red,
                  ),
                  title: Text('${report['type']} • ${report['status']}'),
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
