import '../services/frontend_logs.dart';
import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:enjogerere/utils/constant.dart';

abstract interface class LunaVault {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class DeviceLunaVault implements LunaVault {
  final _storage = const FlutterSecureStorage();
  static const _key = 'luna.session.v1';
  @override Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('auth.signed_out') == true) return null;
    return _storage.read(key: _key);
  }
  @override Future<void> write(String value) async {
    await _storage.write(key: _key, value: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth.signed_out');
  }
  @override Future<void> clear() => _storage.delete(key: _key);
}

class LunaFailure implements Exception {
  final String message;
  final int? status;
  const LunaFailure(this.message, [this.status]);
  @override String toString() => message;
}

/// Separate transport: legacy Api-Token, identity fields and URL loggers never
/// receive a bearer token. Redirects are disabled to keep credentials on origin.
class LunaClient {
  static final instance = LunaClient();
  static const testBuild = bool.fromEnvironment('LUNA_TEST_BUILD');
  static const defaultBase = String.fromEnvironment('LUNA_API_BASE',
      defaultValue: 'https://roman.enjogerere.com/api/luna/v1/');
  final Dio dio;
  final LunaVault vault;
  final Uri base;
  Map<String, dynamic>? _session;
  Future<void>? _refreshing;
  int _generation = 0;
  bool _conservative = false;
  LunaClient({Dio? transport, LunaVault? storage, String baseUrl = defaultBase})
      : dio = transport ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 12), sendTimeout: const Duration(seconds: 8))),
        vault = storage ?? DeviceLunaVault(), base = Uri.parse(baseUrl) {
    if (base.scheme != 'https' || base.host.isEmpty || base.userInfo.isNotEmpty ||
        base.hasQuery || base.hasFragment || !base.path.endsWith('/')) {
      throw ArgumentError('Service requires an HTTPS API base ending in /');
    }
  }
  bool get signedIn => _session != null &&
      Constant.userID == _session!['user_id'].toString();
  bool get conservative => _conservative;
  String? get deviceId => signedIn ? _session!['device_id'] as String : null;

  Future<void> restore() async {
    try {
      final raw = await vault.read();
      if (raw == null) return;
      final s = jsonDecode(raw);
      if (s is! Map<String, dynamic> || s['origin'] != base.toString() ||
          s['user_id'] is! int || !_validTokens(s)) throw const FormatException();
      _session = s;
      _conservative = s['conservative'] == true;
      // Identity is confirmed again by GET profile before entering the app.
    } catch (_) { await clear(); }
  }
  bool _validTokens(Map s) => s['device_id'] is String &&
      s['access_token'] is String && (s['access_token'] as String).length == 64 &&
      s['refresh_token'] is String && (s['refresh_token'] as String).length == 64;

  Future<Map<String, dynamic>> _send(String method, String path,
      {Object? data, Map<String, dynamic>? query, String? token}) async {
    final uri = base.resolve(path);
    if (uri.origin != base.origin || !uri.path.startsWith(base.path)) {
      throw const LunaFailure('Invalid service route');
    }
    try {
      final r = await dio.request(uri.toString(), data: data, queryParameters: query,
          options: Options(method: method, followRedirects: false,
              headers: {'Accept': 'application/json', if (token != null) 'Authorization': 'Bearer $token'}));
      if (r.data is! Map) throw const LunaFailure('Invalid service response');
      final body = Map<String, dynamic>.from(r.data as Map);
      if (body['schema_version'] != 1) throw const LunaFailure('Unsupported service version');
      return body;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      throw LunaFailure(code == 404 ? 'Service is unavailable. Please try again later.' :
          code == 401 ? 'Your session expired or sign-in was rejected.' :
          code == 403 ? 'This account cannot access the requested content.' :
          code == 503 ? 'Service is temporarily unavailable.' :
          'Cannot connect. Please retry.', code);
    }
  }

  Future<int> login(String email, String password, {bool dataSaver = false, bool lowMemory = false}) async {
    await clear();
    final generation = _generation;
    final s = await _send('POST', 'auth/login', data: {
      'email': email.trim(), 'password': password, 'analytics_consent': false,
      'capabilities': {'low_memory': lowMemory, 'data_saver': dataSaver}});
    if (!_validTokens(s)) throw const LunaFailure('Invalid session');
    final profile = await _send('GET', 'profile', token: s['access_token']);
    final user = profile['profile'];
    if (user is! Map || user['id'] is! int || user['id'] <= 0) {
      throw const LunaFailure('Account could not be verified');
    }
    if (generation != _generation) throw const LunaFailure('Sign-in was cancelled');
    _conservative = dataSaver || lowMemory;
    _session = {...s, 'user_id': user['id'], 'origin': base.toString(),
      'conservative': _conservative};
    await vault.write(jsonEncode(_session));
    unawaited(FrontendLogs.instance.acceptLogin(s));
    return user['id'] as int;
  }

  Future<int?> resumeLogin() async {
    await restore();
    if (_session == null) return null;
    final previous = Constant.userID;
    Constant.userID = _session!['user_id'].toString();
    try {
      final r = await request('GET', 'profile');
      final p = r['profile'];
      if (p is! Map || p['id'] != _session?['user_id']) {
        throw const LunaFailure('Account mismatch');
      }
      return p['id'] as int;
    } catch (_) { Constant.userID = previous; rethrow; }
  }

  Future<Map<String, dynamic>> request(String method, String path,
      {Object? data, Map<String, dynamic>? query}) async {
    if (!signedIn) throw const LunaFailure('Please sign in first', 401);
    final generation = _generation;
    final originalToken = _session!['access_token'] as String;
    try {
      final r = await _send(method, path, data: data, query: query, token: _session!['access_token']);
      if (generation != _generation || !signedIn) throw const LunaFailure('Session changed', 401);
      return r;
    } on LunaFailure catch (e) {
      if (e.status != 401) rethrow;
      // A concurrent request may already have rotated the refresh token.
      if (_session?['access_token'] == originalToken) {
        final future = _refreshing ??= _refresh(generation);
        try { await future; } finally { if (identical(_refreshing, future)) _refreshing = null; }
      }
      if (generation != _generation || !signedIn) throw const LunaFailure('Sign in again', 401);
      try {
        final body = await _send(method, path, data: data, query: query, token: _session!['access_token']);
        if (generation != _generation || !signedIn) throw const LunaFailure('Session changed', 401);
        return body;
      } on LunaFailure catch (retry) {
        if (retry.status == 401 && generation == _generation) await clear();
        rethrow;
      }
    }
  }
  Future<void> _refresh(int generation) async {
    try {
      final old = _session!;
      final fresh = await _send('POST', 'auth/refresh', data: {'refresh_token': old['refresh_token']});
      if (!_validTokens(fresh) || fresh['device_id'] != old['device_id']) throw const FormatException();
      if (generation != _generation) return;
      _session = {...old, ...fresh};
      await vault.write(jsonEncode(_session));
    } catch (_) { if (generation == _generation) await clear(); rethrow; }
  }
  Future<void> logout() async {
    final token = _session?['access_token'] as String?;
    await clear();
    if (token != null) {
      unawaited(_send('POST', 'auth/revoke', token: token)
          .timeout(const Duration(seconds: 3))
          .then<void>((_) {}, onError: (Object _, StackTrace __) {}));
    }
  }
  Future<void> clear() async {
    ++_generation; _session = null; _conservative = false;
    await vault.clear();
  }
}

