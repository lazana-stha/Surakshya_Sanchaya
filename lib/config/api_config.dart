import 'package:flutter/foundation.dart';

/// Where the backend API lives.
///
/// The address is deliberately not hardcoded per device. At run time you can
/// point the app at any server:
///
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:3000
///
/// When no override is given, a sensible default per platform is used:
///   * Chrome and desktop : http://localhost:3000
///   * Android emulator   : http://10.0.2.2:3000
///
/// A physical phone cannot use either of those, so it must be started with the
/// computer's reachable LAN address through the `--dart-define` above.
class ApiConfig {
  const ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  static const String _localhost = 'http://localhost:3000';
  static const String _androidEmulator = 'http://10.0.2.2:3000';

  static bool get isOverridden => _override.isNotEmpty;

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _androidEmulator;
    }

    return _localhost;
  }

  static Uri get reportsEndpoint => Uri.parse('$baseUrl/api/reports');
}
