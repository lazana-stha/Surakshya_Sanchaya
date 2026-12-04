import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_strings.dart';
import '../models/report_types.dart';
import '../services/location_service.dart';
import '../services/photo_storage.dart';
import '../services/report_repository.dart';
import '../services/reports_api.dart';
import '../theme/app_theme.dart';

class ReportScreen extends StatefulWidget {
  final DisasterType disaster;
  final ReportStatus status;

  const ReportScreen({super.key, required this.disaster, required this.status});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen>
    with WidgetsBindingObserver {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final ImagePicker imagePicker = ImagePicker();
  final ReportsApi _reportsApi = ReportsApi();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  double? latitude;
  double? longitude;
  bool locating = false;
  bool saving = false;
  bool pickingPhotos = false;

  /// True while we wait for the user to switch location services on. When the
  /// app comes back to the foreground we try a fresh fix again.
  bool _waitingForService = false;

  String? locationMessage;

  final List<String> attachedPhotoPaths = [];
  final Map<String, Uint8List> photoBytes = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    nameController.text =
        ReportRepository.settings.get('name', defaultValue: '') as String;
    WidgetsBinding.instance.addPostFrameCallback((_) => getLocation());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _reportsApi.close();
    nameController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForService) {
      _waitingForService = false;
      getLocation();
    }
  }

  Future<void> getLocation() async {
    if (!mounted || locating) return;
    final s = AppStrings.of(context);

    setState(() {
      locating = true;
      locationMessage = s.locating;
    });

    var result = await LocationService.getCurrentLocation();
    if (!mounted) return;

    // Location is off: ask the user to turn it on.
    if (result.status == LocationStatus.serviceDisabled) {
      final turnOn = await _askToTurnOnLocation(s);
      if (!mounted) return;

      if (turnOn == true) {
        _waitingForService = true;
        await LocationService.openLocationSettings();
      }

      // Whether they declined or went to settings, show what we have right away
      // instead of making them wait.
      result = await LocationService.lastKnownResult();
      if (!mounted) return;
    }

    _apply(result, s);
  }

  Future<bool?> _askToTurnOnLocation(AppStrings s) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.locationOffTitle),
        content: Text(s.locationOffBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.notNow),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(s.openSettings),
          ),
        ],
      ),
    );
  }

  void _apply(LocationResult result, AppStrings s) {
    final position = result.position;
    setState(() {
      latitude = position?.latitude;
      longitude = position?.longitude;
      locationMessage = _message(result, s);
      locating = false;
    });
  }

  String _message(LocationResult result, AppStrings s) {
    final position = result.position;
    final coords = position != null
        ? '${position.latitude}, ${position.longitude}'
        : '';

    switch (result.status) {
      case LocationStatus.success:
        return coords;
      case LocationStatus.lastKnown:
        return '${s.lastKnownLocation}: $coords';
      case LocationStatus.serviceDisabled:
        return position != null ? '${s.lastKnownLocation}: $coords' : s.gpsOff;
      case LocationStatus.permissionDenied:
        return position != null
            ? '${s.lastKnownLocation}: $coords'
            : s.permissionDenied;
      case LocationStatus.unavailable:
        return s.locationFailed;
    }
  }

  Future<void> pickPhotos() async {
    if (pickingPhotos) return;
    final s = AppStrings.of(context);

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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.photosAdded(photos.length))));
      }
    } catch (error, stackTrace) {
      debugPrint('Photo picker error: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.photoAddError(error))));
    } finally {
      if (mounted) {
        setState(() => pickingPhotos = false);
      }
    }
  }

  Future<void> removePhoto(String id) async {
    final s = AppStrings.of(context);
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

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.photoRemoveError(error))));
    }
  }

  Future<void> submitReport() async {
    if (saving) return;
    final s = AppStrings.of(context);

    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    setState(() => saving = true);

    try {
      final name = nameController.text.trim();

      await ReportRepository.settings.put('name', name);

      final report = <String, dynamic>{
        'type': widget.disaster.name,
        'status': widget.status.name,
        'name': name,
        'description': descriptionController.text.trim(),
        'latitude': latitude,
        'longitude': longitude,
        'photoPaths': List<String>.from(attachedPhotoPaths),
        'createdAt': DateTime.now().toIso8601String(),
        'syncStatus': 'pending',
      };

      // Offline-first: store the report on the device first. The online
      // submission below is best-effort and never blocks local saving.
      final key = await ReportRepository.addReport(report);

      final result = await _reportsApi.submitReport(report);
      if (result.success) {
        await ReportRepository.setSyncStatus(key, 'synced');
      } else {
        debugPrint('Report submit failed: ${result.error}');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.success ? s.reportSavedOnline : s.reportSavedOffline,
          ),
        ),
      );

      Navigator.popUntil(context, (route) => route.isFirst);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.reportSaveError(error))));
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.reportDetails),
        backgroundColor: AppTheme.green,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                '${s.disasterLabel}: ${s.disasterName(widget.disaster)}',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${s.statusLabel}: ${s.statusName(widget.status)}',
                style: const TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: nameController,
                inputFormatters: [LengthLimitingTextInputFormatter(60)],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: s.yourName,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.person),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? s.nameRequired
                    : null,
              ),
              const SizedBox(height: 18),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.location_on, color: AppTheme.green),
                  title: Text(s.yourLocation),
                  subtitle: Text(locationMessage ?? s.locationUnknown),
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
              Text(
                s.attachPhotos,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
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
                      ? s.addingPhotos
                      : s.addPhotos(attachedPhotoPaths.length),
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
              TextFormField(
                controller: descriptionController,
                maxLines: 4,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: s.additionalDetails,
                  hintText: s.describeHint,
                  border: const OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: 58,
                child: ElevatedButton.icon(
                  onPressed: saving ? null : submitReport,
                  icon: const Icon(Icons.send),
                  label: Text(saving ? s.saving : s.submitReport),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.green,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
