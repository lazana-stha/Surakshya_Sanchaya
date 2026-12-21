import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../models/auth_user.dart';
import 'auth_api_client.dart';
import 'auth_storage.dart';

enum AuthStatus { unknown, unauthenticated, authenticated }

class AuthService extends ChangeNotifier {
  AuthService._();
  static final AuthService instance = AuthService._();

  final AuthStorage _storage = AuthStorage();
  late final AuthApiClient _api = AuthApiClient(
    storage: _storage,
    onSessionInvalidated: _invalidateFromApi,
  );

  AuthStatus _status = AuthStatus.unknown;
  AuthUser? _user;
  bool _busy = false;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get isBusy => _busy;
  bool get familyCircleCompleted => _user?.familyCircleCompleted == true;
  AuthApiClient get apiClient => _api;

  Future<void> init() async {
    final has = await _storage.hasRefreshToken();
    if (!has) {
      _setUnauthenticated();
      return;
    }
    final cached = await _readCachedUser();
    if (await _storage.isAccessTokenExpired()) {
      final refreshed = await _tryRefreshSafely();
      if (!refreshed.ok) {
        if (refreshed.networkError && cached != null) {
          _user = cached;
          _status = AuthStatus.authenticated;
          notifyListeners();
          return;
        }
        await _storage.clear();
        _setUnauthenticated();
        return;
      }
    }
    try {
      final me = await _api.getAuthed('/api/auth/me');
      _user = AuthUser.fromJson((me['user'] as Map).cast<String, dynamic>());
      await _cacheUser(_user!);
      _status = AuthStatus.authenticated;
      notifyListeners();
    } catch (e) {
      if (e is ApiException && e.statusCode == 401) {
        await _storage.clear();
        _setUnauthenticated();
        return;
      }
      if (cached != null) {
        _user = cached;
        _status = AuthStatus.authenticated;
        notifyListeners();
      } else {
        _setUnauthenticated();
      }
    }
  }

  Future<({bool ok, bool networkError})> _tryRefreshSafely() async {
    final refresh = await _storage.getRefreshToken();
    if (refresh == null || refresh.isEmpty) return (ok: false, networkError: false);
    try {
      final ok = await _api.tryRefresh();
      return (ok: ok, networkError: false);
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        await _storage.clear();
        return (ok: false, networkError: false);
      }
      return (ok: false, networkError: e.isNetwork || e.statusCode == null);
    } catch (_) {
      return (ok: false, networkError: true);
    }
  }

  Future<void> _invalidateFromApi() async {
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  Future<AuthUser> register({
    required String fullName,
    required String email,
    required String password,
    required String confirmPassword,
  }) async {
    _setBusy(true);
    try {
      final body = await _api.postPublic('/api/auth/register', {
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
        'confirmPassword': confirmPassword,
      });
      await _saveAuthResponse(body);
      return _user!;
    } finally {
      _setBusy(false);
    }
  }

  Future<AuthUser> login({required String email, required String password}) async {
    _setBusy(true);
    try {
      final body = await _api.postPublic('/api/auth/login', {
        'email': email.trim(),
        'password': password,
      });
      await _saveAuthResponse(body);
      return _user!;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    _setBusy(true);
    try {
      final refresh = await _storage.getRefreshToken();
      if (refresh != null && refresh.isNotEmpty) {
        try {
          await _api.postPublic('/api/auth/logout', {'refreshToken': refresh});
        } catch (_) {}
      }
    } finally {
      await _storage.clear();
      _user = null;
      _status = AuthStatus.unauthenticated;
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> refreshUser() async {
    final me = await _api.getAuthed('/api/auth/me');
    _user = AuthUser.fromJson((me['user'] as Map).cast<String, dynamic>());
    await _cacheUser(_user!);
    notifyListeners();
  }

  void markFamilyCircleCompleted(bool completed) {
    if (_user == null) return;
    _user = _user!.copyWith(familyCircleCompleted: completed);
    _cacheUser(_user!);
    notifyListeners();
  }

  Future<void> _saveAuthResponse(Map<String, dynamic> body) async {
    await _storage.saveSession(
      accessToken: '${body['accessToken']}',
      refreshToken: '${body['refreshToken']}',
      expiresInSeconds: (body['expiresIn'] is num) ? (body['expiresIn'] as num).toInt() : 900,
    );
    _user = AuthUser.fromJson((body['user'] as Map).cast<String, dynamic>());
    await _cacheUser(_user!);
    _status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> _cacheUser(AuthUser user) async {
    try {
      await _storage.saveUserJson(jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Future<AuthUser?> _readCachedUser() async {
    try {
      final raw = await _storage.getUserJson();
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return AuthUser.fromJson(decoded);
      return AuthUser.fromJson(decoded.cast<String, dynamic>());
    } catch (_) {
      return null;
    }
  }

  void _setUnauthenticated() {
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  void _setBusy(bool value) {
    _busy = value;
    notifyListeners();
  }
}
