import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../services/location_service.dart';
import '../services/photo_storage.dart';
import '../services/report_repository.dart';
import '../theme/app_theme.dart';

class ReportScreen extends StatefulWidget {
  final String disaster;
  final String status;

  const ReportScreen({
    super.key,
    required this.disaster,
    required this.status,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final ImagePicker imagePicker = ImagePicker();

  Position? position;
  bool locating = false;
  bool saving = false;
  bool pickingPhotos = false;

  String locationMessage = 'स्थान पत्ता लगाइएको छैन';

  final List<String> attachedPhotoPaths = [];
  final Map<String, Uint8List> photoBytes = {};

  @override
  void initState() {
    super.initState();
    nameController.text =
        ReportRepository.settings.get('name', defaultValue: '') as String;
    getLocation();
  }

  Future<void> getLocation() async {
    if (!mounted) return;

    setState(() {
      locating = true;
      locationMessage = 'स्थान पत्ता लगाउँदै...';
    });

    try {
      final result = await LocationService.getCurrentLocation();
      if (!mounted) return;

      setState(() {
        position = result.position;
        locationMessage = result.message;
      });
    } catch (error) {
      debugPrint('Location error: $error');
      if (!mounted) return;

      setState(() {
        locationMessage = 'स्थान पत्ता लगाउन सकिएन।';
      });
    } finally {
      if (mounted) {
        setState(() => locating = false);
      }
    }
  }

  Future<void> pickPhotos() async {
    if (pickingPhotos) return;

    setState(() => pickingPhotos = true);

    try {
      final photos = await imagePicker.pickMultiImage(imageQuality: 85);

      for (final photo in photos) {
        final bytes = await photo.readAsBytes();
        final id =
            '${DateTime.now().microsecondsSinceEpoch}_${attachedPhotoPaths.length}';

        await PhotoStorage.save(id, bytes);

        if (!mounted) return;

        setState(() {
          attachedPhotoPaths.add(id);
          photoBytes[id] = bytes;
        });
      }

      if (!mounted) return;

      if (photos.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${photos.length} वटा फोटो थपियो।')),
        );
      }
    } catch (error, stackTrace) {
      debugPrint('Photo picker error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('फोटो थप्न सकिएन: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => pickingPhotos = false);
      }
    }
  }

  Future<void> removePhoto(String id) async {
    try {
      await PhotoStorage.delete(id);
      if (!mounted) return;

      setState(() {
        attachedPhotoPaths.remove(id);
        photoBytes.remove(id);
      });
    } catch (error) {
      debugPrint('Photo deletion error: $error');
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('फोटो हटाउन सकिएन: $error')),
      );
    }
  }

  Future<void> submitReport() async {
    if (saving) return;

    setState(() => saving = true);

    try {
      final name = nameController.text.trim();

      await ReportRepository.settings.put('name', name);

      await ReportRepository.addReport({
        'type': widget.disaster,
        'status': widget.status,
        'name': name,
        'description': descriptionController.text.trim(),
        'latitude': position?.latitude,
        'longitude': position?.longitude,
        'photoPaths': List<String>.from(attachedPhotoPaths),
        'createdAt': DateTime.now().toIso8601String(),
        'syncStatus': 'pending',
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('रिपोर्ट यस उपकरणमा सुरक्षित गरियो।')),
      );

      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('रिपोर्ट सुरक्षित गर्न सकिएन: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('रिपोर्ट विवरण'),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'विपद्: ${widget.disaster}',
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'अवस्था: ${widget.status}',
              style: const TextStyle(fontSize: 17),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'तपाईंको नाम',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 18),
            Card(
              child: ListTile(
                leading: const Icon(Icons.location_on, color: AppTheme.green),
                title: const Text('तपाईंको स्थान (GPS)'),
                subtitle: Text(locationMessage),
                trailing: locating
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: getLocation,
                      ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'फोटो संलग्न गर्नुहोस्',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: pickingPhotos ? null : pickPhotos,
              icon: pickingPhotos
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.add_a_photo),
              label: Text(
                pickingPhotos
                    ? 'फोटो थप्दै...'
                    : 'फोटो थप्नुहोस् (${attachedPhotoPaths.length})',
              ),
            ),
            if (attachedPhotoPaths.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: attachedPhotoPaths.map((id) {
                  final bytes = photoBytes[id];

                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: bytes == null
                            ? Container(
                                width: 100,
                                height: 100,
                                color: Colors.grey.shade200,
                                child: const Icon(Icons.broken_image),
                              )
                            : Image.memory(
                                bytes,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                              ),
                      ),
                      Positioned(
                        right: 0,
                        top: 0,
                        child: IconButton(
                          onPressed: () => removePhoto(id),
                          icon: const Icon(Icons.cancel, color: Colors.red),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 18),
            TextField(
              controller: descriptionController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'थप विवरण (वैकल्पिक)',
                hintText: 'के भएको हो लेख्नुहोस्...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 58,
              child: ElevatedButton.icon(
                onPressed: saving ? null : submitReport,
                icon: const Icon(Icons.send),
                label: Text(
                  saving ? 'सुरक्षित गर्दै...' : 'रिपोर्ट पठाउनुहोस्',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'नोट: अहिले रिपोर्ट यस उपकरणमा मात्र सुरक्षित हुन्छ। '
              'इन्टरनेट वा अफलाइन सञ्चारमार्फत पठाउने सुविधा पछि थपिनेछ।',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
