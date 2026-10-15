import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/family_circle_report.dart';
import '../services/family_circle_store.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/report_details_view.dart';

/// Report preview where the user decides whether to share an emergency report
/// with their Family Circle.
///
/// The report details are always shown first, so the user can inspect the
/// report before answering the sharing question. Sharing is a separate,
/// explicit choice: "Not now" returns to the Family Circle list without
/// sharing, and a share only sets a local flag — nothing is transmitted to
/// any person or device.
class FamilyReportPreviewScreen extends StatefulWidget {
  const FamilyReportPreviewScreen({super.key, required this.report});

  final FamilyCircleReport report;

  @override
  State<FamilyReportPreviewScreen> createState() =>
      _FamilyReportPreviewScreenState();
}

class _FamilyReportPreviewScreenState extends State<FamilyReportPreviewScreen> {
  /// Guards against repeated taps while the simulated share is being stored.
  bool _sharing = false;

  /// True only after the user shares from this screen, so the confirmation
  /// can word it as a new success rather than an older selection.
  bool _justShared = false;

  Future<void> _share() async {
    if (_sharing) return;

    final store = FamilyCircleStore.instance;
    if (store.isShared(widget.report.id)) return;

    setState(() => _sharing = true);

    // Simulated local share: no network request and no other device involved.
    await store.shareReport(widget.report.id);

    if (!mounted) return;
    setState(() {
      _sharing = false;
      _justShared = true;
    });
  }

  void _backToFamilyCircle() => Navigator.pop(context);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final shared = FamilyCircleStore.instance.isShared(widget.report.id);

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
            record: widget.report.toRecord(s.isNe),
            imageAsset: widget.report.imageAsset,
            isSample: widget.report.isSample,
          ),
          const SizedBox(height: 20),
          shared ? _confirmation(s) : _shareQuestion(s),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _shareQuestion(AppStrings s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.groups, size: 34, color: AppTheme.green),
            const SizedBox(height: 10),
            Text(
              s.shareQuestion,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _sharing ? null : _share,
                icon: _sharing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.group_add),
                label: Text(s.shareWithFamily),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 54,
              child: OutlinedButton(
                onPressed: _backToFamilyCircle,
                child: Text(s.notNow),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _confirmation(AppStrings s) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.check_circle, size: 52, color: AppTheme.green),
            const SizedBox(height: 10),
            Text(
              s.shareSuccessTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _justShared ? s.shareSuccessBody : s.shareAlreadySelected,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14.5),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.shade400),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 18,
                    color: Colors.amber.shade800,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.shareSimulatedNote,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _backToFamilyCircle,
                icon: const Icon(Icons.arrow_back),
                label: Text(s.backToFamilyCircle),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
