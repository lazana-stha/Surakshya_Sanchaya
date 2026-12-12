import 'package:geolocator/geolocator.dart';

/// Outcome of a location lookup. The UI turns this into a localized message.
enum LocationStatus {
  /// A fresh fix was obtained.
  success,

  /// A fresh fix was not possible, so a previously recorded location is used.
  lastKnown,

  /// Location services are switched off.
  serviceDisabled,

  /// The user has not granted location permission.
  permissionDenied,

  /// No location at all is available.
  unavailable,
}

class LocationResult {
  final Position? position;
  final LocationStatus status;

  const LocationResult({required this.position, required this.status});
}

class LocationService {
  /// How long we wait for a fresh fix before falling back to the last known
  /// location.
  static const Duration defaultTimeout = Duration(seconds: 12);

  static Future<bool> isServiceEnabled() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  /// The most recent location the device recorded, if any.
  static Future<Position?> lastKnown() async {
    try {
      return await Geolocator.getLastKnownPosition();
    } catch (_) {
      return null;
    }
  }

  /// Wraps the last known location in a [LocationResult].
  static Future<LocationResult> lastKnownResult() async {
    final position = await lastKnown();
    return LocationResult(
      position: position,
      status: position != null
          ? LocationStatus.lastKnown
          : LocationStatus.unavailable,
    );
  }

  /// Tries to get a fresh location. If services are off, permission is denied,
  /// or the fix takes longer than [timeout], it returns the last known location
  /// instead of waiting.
  static Future<LocationResult> getCurrentLocation({
    Duration timeout = defaultTimeout,
  }) async {
    if (!await isServiceEnabled()) {
      return LocationResult(
        position: await lastKnown(),
        status: LocationStatus.serviceDisabled,
      );
    }

    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return LocationResult(
          position: await lastKnown(),
          status: LocationStatus.permissionDenied,
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      ).timeout(timeout);

      return LocationResult(position: position, status: LocationStatus.success);
    } catch (_) {
      return lastKnownResult();
    }
  }
}
