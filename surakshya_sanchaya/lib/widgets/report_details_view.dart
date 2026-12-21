import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../formats/report_time.dart';
import '../l10n/app_strings.dart';
import '../models/report_record.dart';
import '../services/photo_storage.dart';
import '../theme/app_theme.dart';

/// Shared layout for showing every field of an emergency report.
///
/// Used by the saved report detail screen, the notification detail screen and
/// the Family Circle report preview, so all of them present exactly the same
/// information. Sample reports additionally get a clear "sample data" badge
/// and show their bundled picture instead of photos stored on the device.
class ReportDetailsView extends StatelessWidget {
  const ReportDetailsView({
    super.key,
    required this.record,
    this.imageAsset,
    this.isSample = false,
  });

  final ReportRecord record;

  /// Picture bundled with the app, used for sample reports only.
  final String? imageAsset;

  /// True when the record is fictional sample data rather than a saved report.
  final bool isSample;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    final typeLabel = record.type != null
        ? s.disasterName(record.type!)
        : record.typeRaw;
    final statusLabel = record.status != null
        ? s.statusName(record.status!)
        : record.statusRaw;
    final statusColor = record.isSafe ? AppTheme.green : AppTheme.red;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isSample) ...[_SampleDataBadge(s: s), const SizedBox(height: 10)],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(20),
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
                    child: Text(typeLabel, style: Theme.of(context).textTheme.titleLarge),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Pill(label: statusLabel, color: statusColor),
                  if (!isSample)
                    _Pill(
                      label: s.syncLabel(record.syncStatus),
                      color: record.isSynced
                          ? AppTheme.green
                          : record.isFailed
                              ? AppTheme.red
                              : const Color(0xFFB26A00),
                      icon: record.isSynced
                          ? Icons.cloud_done_rounded
                          : record.isFailed
                              ? Icons.cloud_off_rounded
                              : Icons.cloud_upload_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 6),
              _Row(label: s.fieldName, value: record.name),
              _Row(label: s.fieldDescription, value: record.description),
              _Row(
                label: s.fieldLocation,
                value: record.hasLocation
                    ? '${record.latitude}, ${record.longitude}'
                    : s.notAvailable,
              ),
              _Row(label: s.fieldTime, value: formatReportTime(record.createdAt)),
            ],
          ),
        ),
        if (imageAsset != null) ...[
          const SizedBox(height: 16),
          Text(
            s.photosHeading,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              imageAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 180,
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
        ] else if (record.hasPhotos) ...[
          const SizedBox(height: 16),
          Text(
            s.photosHeading,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final id in record.photoIds) _StoredPhotoTile(photoId: id),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
        ],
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
          Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

/// Small badge that makes it obvious a record is fictional sample data.
class _SampleDataBadge extends StatelessWidget {
  const _SampleDataBadge({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.green.withAlpha(18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.green.withAlpha(90)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.dataset_outlined, size: 15, color: AppTheme.green),
          const SizedBox(width: 6),
          Text(
            s.sampleDataLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.green,
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders one photo that is stored on the device for a real report.
class _StoredPhotoTile extends StatefulWidget {
  const _StoredPhotoTile({required this.photoId});

  final String photoId;

  @override
  State<_StoredPhotoTile> createState() => _StoredPhotoTileState();
}

class _StoredPhotoTileState extends State<_StoredPhotoTile> {
  late final Future<Uint8List?> _future = PhotoStorage.read(widget.photoId);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FutureBuilder<Uint8List?>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return Container(
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: const Center(child: CircularProgressIndicator()),
            );
          }
          final bytes = snap.data;
          if (bytes == null) {
            return Card(
              child: SizedBox(
                height: 80,
                child: Center(child: Text(s.photoUnavailable)),
              ),
            );
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.memory(bytes, fit: BoxFit.cover),
          );
        },
      ),
    );
  }
}
