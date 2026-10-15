import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/family_circle_report.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/report_details_view.dart';

/// Read-only emergency report details, opened from the notification list.
///
/// It shows the same fields as the saved report detail screen, but for a
/// sample report. Sharing stays a separate, explicit decision made on the
/// Family Circle preview screen.
class EmergencyReportDetailsScreen extends StatelessWidget {
  const EmergencyReportDetailsScreen({super.key, required this.report});

  final FamilyCircleReport report;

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
        children: [
          ReportDetailsView(
            record: report.toRecord(s.isNe),
            imageAsset: report.imageAsset,
            isSample: report.isSample,
          ),
        ],
      ),
    );
  }
}
