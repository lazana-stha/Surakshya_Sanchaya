import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/api_config.dart';
import '../auth/auth_storage.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.isNetwork = false});
  final String message;
  final int? statusCode;
  final bool isNetwork;
  @override
  String toString() => message;
}

class AuthApiClient {
  AuthApiClient({http.Client? client, AuthStorage? storage, String? baseUrl, this.onSessionInvalidated})
      : _client = client ?? http.Client(),
        _storage = storage ?? AuthStorage(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl;

  final http.Client _client;
  final AuthStorage _storage;
  final String _baseUrl;
  final Future<void> Function()? onSessionInvalidated;
  static const Duration timeout = Duration(seconds: 15);
  bool _refreshing = false;

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<Map<String, dynamic>> postPublic(String path, Map<String, dynamic> body) async {
    try {
      final res = await _client
          .post(_uri(path), headers: const {'Content-Type': 'application/json'}, body: jsonEncode(body))
          .timeout(timeout);
      return _handle(res);
    } on TimeoutException {
      throw ApiException(
        'The server did not answer in time. Check that the backend is running at $_baseUrl.',
        isNetwork: true,
      );
    } on http.ClientException catch (e) {
      final detail = e.message.isNotEmpty ? e.message : 'Network request failed.';
      throw ApiException(
        '$detail (server: $_baseUrl). Make sure the backend is running and the API address is correct for this device.',
        isNetwork: true,
      );
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException(
        'Network error. Check your connection and that the backend is running at $_baseUrl.',
        isNetwork: true,
      );
    }
  }

  Future<Map<String, dynamic>> getAuthed(String path) async {
    final token = await _ensureAccessToken();
    try {
      final res = await _client
          .get(_uri(path), headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'})
          .timeout(timeout);
      if (res.statusCode == 401) {
        final refreshed = await tryRefresh();
        if (refreshed) return await getAuthed(path);
        await _notifySessionInvalidated();
        throw ApiException('Session expired. Please log in again.', statusCode: 401);
      }
      return _handle(res);
    } on TimeoutException {
      throw ApiException('The server did not answer in time.', isNetwork: true);
    } on http.ClientException catch (e) {
      throw ApiException(e.message, isNetwork: true);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error. Please check your connection.', isNetwork: true);
    }
  }

  Future<Map<String, dynamic>> postAuthed(String path, Map<String, dynamic> body) async {
    final token = await _ensureAccessToken();
    try {
      final res = await _client
          .post(_uri(path),
              headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'},
              body: jsonEncode(body))
          .timeout(timeout);
      if (res.statusCode == 401) {
        final refreshed = await tryRefresh();
        if (refreshed) return await postAuthed(path, body);
        await _notifySessionInvalidated();
        throw ApiException('Session expired. Please log in again.', statusCode: 401);
      }
      return _handle(res);
    } on TimeoutException {
      throw ApiException('The server did not answer in time.', isNetwork: true);
    } on http.ClientException catch (e) {
      throw ApiException(e.message, isNetwork: true);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error. Please check your connection.', isNetwork: true);
    }
  }

  Future<Map<String, dynamic>> deleteAuthed(String path) async {
    final token = await _ensureAccessToken();
    try {
      final res = await _client
          .delete(_uri(path), headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'})
          .timeout(timeout);
      if (res.statusCode == 401) {
        final refreshed = await tryRefresh();
        if (refreshed) return await deleteAuthed(path);
        await _notifySessionInvalidated();
        throw ApiException('Session expired. Please log in again.', statusCode: 401);
      }
      return _handle(res);
    } on TimeoutException {
      throw ApiException('The server did not answer in time.', isNetwork: true);
    } on http.ClientException catch (e) {
      throw ApiException(e.message, isNetwork: true);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error. Please check your connection.', isNetwork: true);
    }
  }

  Future<void> _notifySessionInvalidated() async {
    await _storage.clear();
    final callback = onSessionInvalidated;
    if (callback != null) await callback();
  }

  Future<String> _ensureAccessToken() async {
    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) {
      await _notifySessionInvalidated();
      throw ApiException('Not signed in.', statusCode: 401);
    }
    if (await _storage.isAccessTokenExpired()) {
      final ok = await tryRefresh();
      if (!ok) {
        await _notifySessionInvalidated();
        throw ApiException('Session expired. Please log in again.', statusCode: 401);
      }
      final refreshed = await _storage.getAccessToken();
      if (refreshed == null) {
        await _notifySessionInvalidated();
        throw ApiException('Session expired. Please log in again.', statusCode: 401);
      }
      return refreshed;
    }
    return token;
  }

  Future<bool> tryRefresh() async {
    if (_refreshing) return false;
    _refreshing = true;
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;
      final res = await _client
          .post(_uri('/api/auth/refresh'),
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({'refreshToken': refreshToken}))
          .timeout(timeout);
      if (res.statusCode == 200) {
        final body = _decode(res.body);
        if (body == null) {
          await _storage.clear();
          return false;
        }
        await _storage.saveSession(
          accessToken: '${body['accessToken']}',
          refreshToken: '${body['refreshToken']}',
          expiresInSeconds: (body['expiresIn'] is num) ? (body['expiresIn'] as num).toInt() : 900,
        );
        return true;
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        await _storage.clear();
        return false;
      }
      // Other server errors: do not clear session; treat as temporary failure.
      throw ApiException('Session refresh failed (${res.statusCode}).', statusCode: res.statusCode);
    } on TimeoutException {
      throw ApiException('The server did not answer in time.', isNetwork: true);
    } on http.ClientException catch (e) {
      throw ApiException(e.message, isNetwork: true);
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Network error. Please check your connection.', isNetwork: true);
    } finally {
      _refreshing = false;
    }
  }

  Map<String, dynamic> _handle(http.Response res) {
    final body = _decode(res.body) ?? <String, dynamic>{};
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    throw ApiException(_extractError(body, res.statusCode), statusCode: res.statusCode);
  }

  static Map<String, dynamic>? _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.map((k, v) => MapEntry('$k', v));
      return null;
    } catch (_) {
      return null;
    }
  }

  static String _extractError(Map<String, dynamic> body, int statusCode) {
    final details = body['details'];
    if (details is List && details.isNotEmpty) return details.map((e) => '$e').join('\n');
    final err = body['error'];
    if (err is String && err.isNotEmpty) return err;
    return 'Request failed ($statusCode).';
  }

  void dispose() => _client.close();
}
