import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/report_record.dart';
import '../services/photo_storage.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/report_details_view.dart';

class ReportDetailScreen extends StatelessWidget {
  final dynamic reportKey;

  const ReportDetailScreen({super.key, required this.reportKey});

  Future<void> _confirmDelete(BuildContext context, ReportRecord record) async {
    final s = AppStrings.of(context);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteReportTitle),
        content: Text(s.deleteReportBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.delete, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (ok != true || !context.mounted) return;

    // Remove the attached photos first. A missing or unreadable photo must
    // never block removing the report itself.
    for (final id in record.photoIds) {
      try {
        await PhotoStorage.delete(id);
      } catch (_) {
        // Ignore and continue.
      }
    }

    try {
      await ReportRepository.deleteReport(record.key);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.deleteError)));
      }
      return;
    }

    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final record = ReportRepository.record(reportKey);

    if (record == null) {
      return Scaffold(
        appBar: AppBar(
          title: Text(s.reportDetails),
          backgroundColor: AppTheme.green,
          foregroundColor: Colors.white,
          actions: const [LanguageMenuButton()],
        ),
        body: Center(child: Text(s.reportNotFound)),
      );
    }

    // Shared detail layout, also used by the notification detail screen and
    // the Family Circle report preview.
    return Scaffold(
      appBar: AppBar(
        title: Text(s.reportDetails),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: [
          const LanguageMenuButton(),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, record),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [ReportDetailsView(record: record)],
      ),
    );
  }
}
