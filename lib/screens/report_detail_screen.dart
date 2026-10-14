import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/app_strings.dart';
import '../models/report_types.dart';
import '../services/photo_storage.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import '../widgets/language_menu_button.dart';
import 'report_list_screen.dart';

class ReportDetailScreen extends StatelessWidget {
  final dynamic reportKey;

  const ReportDetailScreen({super.key, required this.reportKey});

  Future<void> _confirmDelete(
    BuildContext context,
    List<String> photoIds,
  ) async {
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
            child: Text(
              s.delete,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (ok != true) return;

    for (final id in photoIds) {
      await PhotoStorage.delete(id);
    }
    await ReportRepository.deleteReport(reportKey);

    if (context.mounted) Navigator.pop(context);
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 110,
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(child: Text(value.isEmpty ? '—' : value)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final r = ReportRepository.report(reportKey);

    if (r == null) {
      return Scaffold(body: Center(child: Text(s.reportNotFound)));
    }

    final type = DisasterType.fromStored(r['type'] as String?);
    final status = ReportStatus.fromStored(r['status'] as String?);
    final typeLabel =
        type != null ? s.disasterName(type) : '${r['type'] ?? ''}';
    final statusLabel =
        status != null ? s.statusName(status) : '${r['status'] ?? ''}';

    final synced = r['syncStatus'] == 'synced';
    final syncLabel = synced ? s.syncSynced : s.syncPending;

    final photoIds = List<String>.from(r['photoPaths'] ?? const []);
    final lat = r['latitude'];
    final lng = r['longitude'];

    return Scaffold(
      appBar: AppBar(
        title: Text(s.reportDetails),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: [
          const LanguageMenuButton(),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, photoIds),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _row(s.fieldDisaster, typeLabel),
          _row(s.statusLabel, statusLabel),
          _row(s.fieldName, '${r['name'] ?? ''}'),
          _row(s.fieldDescription, '${r['description'] ?? ''}'),
          _row(
            s.fieldLocation,
            (lat != null && lng != null) ? '$lat, $lng' : s.notAvailable,
          ),
          _row(s.fieldTime, ReportsListScreen.formatDate(r['createdAt'] as String?)),
          _row(s.fieldSync, syncLabel),
          if (photoIds.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              s.photosHeading,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            for (final id in photoIds) _PhotoTile(photoId: id),
          ],
        ],
      ),
    );
  }
}

class _PhotoTile extends StatefulWidget {
  final String photoId;
  const _PhotoTile({required this.photoId});

  @override
  State<_PhotoTile> createState() => _PhotoTileState();
}

class _PhotoTileState extends State<_PhotoTile> {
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
              height: 200,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final bytes = snap.data;
          if (bytes == null) {
            return SizedBox(
              height: 80,
              child: Center(child: Text(s.photoUnavailable)),
            );
          }
          return ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.memory(bytes, fit: BoxFit.cover),
          );
        },
      ),
    );
  }
}
