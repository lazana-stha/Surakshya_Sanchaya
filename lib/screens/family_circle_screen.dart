import 'package:flutter/material.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../models/family_circle_report.dart';
import '../models/report_types.dart';
import '../services/family_circle_store.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import 'family_report_preview_screen.dart';

/// The Family Circle screen: emergency reports that the user may choose to
/// share with their family.
///
/// This is deliberately not a messaging screen. There are no chat contacts,
/// conversation previews or message bubbles here — only emergency reports.
/// Tapping a report opens its preview, where sharing is an explicit decision.
class FamilyCircleScreen extends StatelessWidget {
  const FamilyCircleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final store = FamilyCircleStore.instance;
    final reports = FamilyCircleReport.samples;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.familyCircle),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: const [LanguageMenuButton()],
      ),
      body: reports.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  s.noFamilyReports,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            )
          : ListenableBuilder(
              listenable: store,
              builder: (context, _) {
                return ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        s.familyCircleIntro,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(12),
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
                              s.familyCircleSampleNote,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final report in reports) ...[
                      _FamilyReportCard(
                        report: report,
                        typeLabel: s.disasterName(report.type),
                        statusLabel: s.statusName(report.status),
                        namePrefix: s.fieldName,
                        description: report.toRecord(s.isNe).description,
                        locationLabel: report.hasLocation
                            ? '${report.latitude}, ${report.longitude}'
                            : s.notAvailable,
                        dateLabel: formatReportTime(report.createdAt),
                        shared: store.isShared(report.id),
                        sharedLabel: s.shareStateShared,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  FamilyReportPreviewScreen(report: report),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                );
              },
            ),
    );
  }
}

/// One sample emergency report offered for family sharing.
class _FamilyReportCard extends StatelessWidget {
  const _FamilyReportCard({
    required this.report,
    required this.typeLabel,
    required this.statusLabel,
    required this.namePrefix,
    required this.description,
    required this.locationLabel,
    required this.dateLabel,
    required this.shared,
    required this.sharedLabel,
    required this.onTap,
  });

  final FamilyCircleReport report;
  final String typeLabel;
  final String statusLabel;
  final String namePrefix;
  final String description;
  final String locationLabel;
  final String dateLabel;
  final bool shared;
  final String sharedLabel;
  final VoidCallback onTap;

  IconData get _leadingIcon => switch (report.type) {
    DisasterType.landslide => Icons.terrain,
    DisasterType.flood => Icons.water_drop,
    DisasterType.earthquake => Icons.vibration,
    DisasterType.fire => Icons.local_fire_department,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Thumbnail(icon: _leadingIcon, imageAsset: report.imageAsset),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '$typeLabel • $statusLabel',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                        ),
                        if (shared) _SharedChip(label: sharedLabel),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$namePrefix: ${report.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _Meta(
                          icon: Icons.location_on_outlined,
                          label: locationLabel,
                        ),
                        _Meta(icon: Icons.schedule, label: dateLabel),
                        if (report.hasImage)
                          const _Meta(icon: Icons.photo_outlined, label: ''),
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

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.icon, required this.imageAsset});

  final IconData icon;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    const size = 68.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size,
        height: size,
        child: imageAsset == null
            ? ColoredBox(
                color: AppTheme.green.withAlpha(30),
                child: Icon(icon, size: 30, color: AppTheme.green),
              )
            : Image.asset(
                imageAsset!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: AppTheme.green.withAlpha(30),
                  child: Icon(icon, size: 30, color: AppTheme.green),
                ),
              ),
      ),
    );
  }
}

class _SharedChip extends StatelessWidget {
  const _SharedChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.green.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.green.withAlpha(120)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check, size: 14, color: AppTheme.green),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.green,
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
        Icon(icon, size: 14, color: Colors.grey.shade600),
        if (label.isNotEmpty) ...[
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      ],
    );
  }
}
