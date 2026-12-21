import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/app_strings.dart';
import '../models/report_types.dart';
import '../services/location_service.dart';
import '../services/photo_storage.dart';
import '../services/report_repository.dart';
import '../services/report_sync_service.dart';
import '../theme/app_theme.dart';

class ReportScreen extends StatefulWidget {
  final DisasterType disaster;
  final ReportStatus status;

  /// Injectable for tests. Production uses the shared sync service.
  final ReportSyncService? syncService;

  const ReportScreen({
    super.key,
    required this.disaster,
    required this.status,
    this.syncService,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen>
    with WidgetsBindingObserver {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final ImagePicker imagePicker = ImagePicker();
  late final ReportSyncService _syncService =
      widget.syncService ?? ReportSyncService.instance;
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

      // Offline-first: the report is durable in Hive before any network call.
      // Upload is best-effort; connection problems only leave it pending.
      final key = await ReportRepository.addReport(report);
      await _syncService.uploadReport(key);

      if (!mounted) return;

      final synced = ReportRepository.record(key)?.isSynced ?? false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(synced ? s.reportSavedSynced : s.reportSavedPending),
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
    final isEmergency = widget.status == ReportStatus.emergency;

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
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: (isEmergency ? AppTheme.red : AppTheme.green)
                            .withAlpha(20),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isEmergency
                            ? Icons.emergency_share_rounded
                            : Icons.verified_user_rounded,
                        color: isEmergency ? AppTheme.red : AppTheme.green,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.disasterName(widget.disaster),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: (isEmergency ? AppTheme.red : AppTheme.green)
                                  .withAlpha(18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              s.statusName(widget.status),
                              style: TextStyle(
                                color: isEmergency ? AppTheme.red : AppTheme.green,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.greenSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.cloud_upload_outlined, color: AppTheme.green, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.offlineReportHint,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: nameController,
                inputFormatters: [LengthLimitingTextInputFormatter(60)],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: s.yourName,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? s.nameRequired
                    : null,
              ),
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.greenSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.my_location_rounded, color: AppTheme.green),
                  ),
                  title: Text(s.yourLocation),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(locationMessage ?? s.locationUnknown),
                  ),
                  trailing: locating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : IconButton(
                          tooltip: s.yourLocation,
                          icon: const Icon(Icons.refresh_rounded),
                          onPressed: getLocation,
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.attachPhotos,
                style: Theme.of(context).textTheme.titleMedium,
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
                    : const Icon(Icons.add_a_photo_outlined),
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
                          borderRadius: BorderRadius.circular(12),
                          child: bytes == null
                              ? Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.broken_image_outlined),
                                )
                              : Image.memory(
                                  bytes,
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.cover,
                                ),
                        ),
                        Positioned(
                          right: 2,
                          top: 2,
                          child: Material(
                            color: Colors.black54,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => removePhoto(id),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close_rounded,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 16),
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
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: saving ? null : submitReport,
                  icon: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(saving ? s.saving : s.submitReport),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isEmergency ? AppTheme.red : AppTheme.green,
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
