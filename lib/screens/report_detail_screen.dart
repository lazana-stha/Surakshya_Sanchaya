import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/photo_storage.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';
import 'report_list_screen.dart';

class ReportDetailScreen extends StatelessWidget {
  final dynamic reportKey;

  const ReportDetailScreen({super.key, required this.reportKey});

  Future<void> _confirmDelete(
    BuildContext context,
    List<String> photoIds,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('रिपोर्ट मेट्ने?'),
        content: const Text(
          'यो रिपोर्ट र यसका फोटोहरू स्थायी रूपमा हटाइनेछन्।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('रद्द गर्नुहोस्'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'मेट्नुहोस्',
              style: TextStyle(color: Colors.red),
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
    final r = ReportRepository.report(reportKey);
    if (r == null) {
      return const Scaffold(body: Center(child: Text('रिपोर्ट फेला परेन।')));
    }

    final photoIds = List<String>.from(r['photoPaths'] ?? const []);
    final lat = r['latitude'];
    final lng = r['longitude'];

    return Scaffold(
      appBar: AppBar(
        title: const Text('रिपोर्ट विवरण'),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, photoIds),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _row('प्रकोप', '${r['type'] ?? ''}'),
          _row('अवस्था', '${r['status'] ?? ''}'),
          _row('नाम', '${r['name'] ?? ''}'),
          _row('विवरण', '${r['description'] ?? ''}'),
          _row(
            'स्थान',
            (lat != null && lng != null) ? '$lat, $lng' : 'उपलब्ध छैन',
          ),
          _row('समय', ReportsListScreen.formatDate(r['createdAt'] as String?)),
          _row('Sync', '${r['syncStatus'] ?? ''}'),
          if (photoIds.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'फोटोहरू',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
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
            return const SizedBox(
              height: 80,
              child: Center(child: Text('फोटो उपलब्ध छैन')),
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
