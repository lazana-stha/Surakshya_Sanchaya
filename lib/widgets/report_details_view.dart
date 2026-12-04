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

  static Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(child: Text(value.isEmpty ? '-' : value)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    final typeLabel = record.type != null
        ? s.disasterName(record.type!)
        : record.typeRaw;
    final statusLabel = record.status != null
        ? s.statusName(record.status!)
        : record.statusRaw;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isSample) ...[_SampleDataBadge(s: s), const SizedBox(height: 10)],
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                _row(s.fieldDisaster, typeLabel),
                _row(s.statusLabel, statusLabel),
                _row(s.fieldName, record.name),
                _row(s.fieldDescription, record.description),
                _row(
                  s.fieldLocation,
                  record.hasLocation
                      ? '${record.latitude}, ${record.longitude}'
                      : s.notAvailable,
                ),
                _row(s.fieldTime, formatReportTime(record.createdAt)),
                if (!isSample)
                  _row(s.fieldSync, record.isSynced ? s.syncSynced : s.syncPending),
              ],
            ),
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
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              imageAsset!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                height: 180,
                color: Colors.grey.shade200,
                child: const Icon(Icons.broken_image),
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

/// Small badge that makes it obvious a record is fictional sample data.
class _SampleDataBadge extends StatelessWidget {
  const _SampleDataBadge({required this.s});

  final AppStrings s;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.green.withAlpha(22),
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
            return const SizedBox(
              height: 180,
              child: Center(child: CircularProgressIndicator()),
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
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(bytes, fit: BoxFit.cover),
          );
        },
      ),
    );
  }
}
