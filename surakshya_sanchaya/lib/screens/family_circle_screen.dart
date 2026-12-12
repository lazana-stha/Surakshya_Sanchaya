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
/// conversation previews or message bubbles here -- only emergency reports.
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
                  padding: const EdgeInsets.all(16),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppTheme.greenSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.groups_rounded, color: AppTheme.green),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.familyCircleIntro,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppTheme.muted,
                                    height: 1.45,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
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
                      const SizedBox(height: 12),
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
    DisasterType.landslide => Icons.terrain_rounded,
    DisasterType.flood => Icons.water_drop_rounded,
    DisasterType.earthquake => Icons.vibration_rounded,
    DisasterType.fire => Icons.local_fire_department_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final statusColor = report.status == ReportStatus.emergency ? AppTheme.red : AppTheme.green;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            typeLabel,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        if (shared) _SharedChip(label: sharedLabel),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withAlpha(18),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$namePrefix: ${report.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        _Meta(
                          icon: Icons.location_on_outlined,
                          label: locationLabel,
                        ),
                        _Meta(icon: Icons.schedule_rounded, label: dateLabel),
                        if (report.hasImage)
                          const _Meta(icon: Icons.photo_outlined, label: 'Photo'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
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
    const size = 76.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: size,
        height: size,
        child: imageAsset == null
            ? ColoredBox(
                color: AppTheme.greenSoft,
                child: Icon(icon, size: 30, color: AppTheme.green),
              )
            : Image.asset(
                imageAsset!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: AppTheme.greenSoft,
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppTheme.green.withAlpha(20),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.green.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle, size: 14, color: AppTheme.green),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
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
        Icon(icon, size: 14, color: AppTheme.muted),
        if (label.isNotEmpty) ...[
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 180),
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ],
    );
  }
}
