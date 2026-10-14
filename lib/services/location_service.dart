import 'package:geolocator/geolocator.dart';

class LocationResult {
  final Position? position;
  final String message;

  const LocationResult({required this.position, required this.message});
}

class LocationService {
  static Future<LocationResult> getCurrentLocation() async {
    final enabled = await Geolocator.isLocationServiceEnabled();

    if (!enabled) {
      return const LocationResult(
        position: null,
        message: 'GPS बन्द छ। सेटिङमा गएर खोल्नुहोस्।',
      );
    }

    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return const LocationResult(
        position: null,
        message: 'स्थान अनुमति दिइएको छैन।',
      );
    }

    final position = await Geolocator.getCurrentPosition();

    return LocationResult(
      position: position,
      message: '${position.latitude}, ${position.longitude}',
    );
  }
}
