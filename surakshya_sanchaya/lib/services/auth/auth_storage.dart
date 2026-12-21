import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  AuthStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              webOptions: WebOptions(dbName: 'surakshya_auth', publicKey: 'surakshya_auth_key'),
            );

  static const _accessTokenKey = 'access_token';
  static const _refreshTokenKey = 'refresh_token';
  static const _expiresAtKey = 'access_expires_at';
  static const _userJsonKey = 'cached_user_json';

  final FlutterSecureStorage _storage;

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required int expiresInSeconds,
  }) async {
    final expiresAt = DateTime.now()
        .add(Duration(seconds: expiresInSeconds - 30))
        .millisecondsSinceEpoch
        .toString();
    await Future.wait([
      _storage.write(key: _accessTokenKey, value: accessToken),
      _storage.write(key: _refreshTokenKey, value: refreshToken),
      _storage.write(key: _expiresAtKey, value: expiresAt),
    ]);
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessTokenKey);
  Future<String?> getRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<bool> hasRefreshToken() async {
    final token = await getRefreshToken();
    return token != null && token.isNotEmpty;
  }

  Future<bool> isAccessTokenExpired() async {
    final raw = await _storage.read(key: _expiresAtKey);
    if (raw == null) return true;
    final ms = int.tryParse(raw);
    if (ms == null) return true;
    return DateTime.now().millisecondsSinceEpoch >= ms;
  }

  Future<void> saveUserJson(String json) => _storage.write(key: _userJsonKey, value: json);
  Future<String?> getUserJson() => _storage.read(key: _userJsonKey);
  Future<void> clearUserJson() => _storage.delete(key: _userJsonKey);

  Future<void> clear() async {
    try {
      await Future.wait([
        _storage.delete(key: _accessTokenKey),
        _storage.delete(key: _refreshTokenKey),
        _storage.delete(key: _expiresAtKey),
        _storage.delete(key: _userJsonKey),
      ]);
    } catch (e) {
      debugPrint('AuthStorage.clear error: $e');
      try {
        await _storage.deleteAll();
      } catch (_) {}
    }
  }
}
