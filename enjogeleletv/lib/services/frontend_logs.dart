import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../utils/constant.dart';

enum ReportDelivery { queued, received }

/// Private, bounded offline reporting. Uses its own transport to avoid error loops.
class FrontendLogs {
  FrontendLogs._({Dio? transport}) : _dio = transport ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 5), receiveTimeout: const Duration(seconds: 5)));
  @visibleForTesting
  factory FrontendLogs.forTesting(Dio transport) => FrontendLogs._(transport: transport);
  static final instance = FrontendLogs._();
  static const capacity = 200;
  static const maxAge = Duration(days: 7);
  final Dio _dio;
  final delivery = ValueNotifier<Map<String, ReportDelivery>>(const {});
  void _markDelivery(String action, ReportDelivery state) {
    final next = Map<String, ReportDelivery>.from(delivery.value);
    next.remove(action); next[action] = state;
    while (next.length > capacity) { next.remove(next.keys.first); }
    delivery.value = Map.unmodifiable(next);
  }
  final _vault = const FlutterSecureStorage();
  int _generation = 0;
  bool _disposed = false;
  final List<Map<String, dynamic>> _queue = [];
  SharedPreferences? _prefs;
  Timer? _timer;
  String _token = '';
  String _version = 'unknown';
  int _expires = 0;
  int _failures = 0;
  bool _sending = false;
  bool _enabled = true;
  int get identityRevision => _generation;
  Future<void>? _initializing;
  Future<void> _writes = Future.value();
  Future<void> initialize() => _initializing ??= _initialize();

  Future<void> _initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      _token = await _vault.read(key: 'frontend_log_token') ?? '';
      _expires = _prefs?.getInt('frontend_log_expiry') ?? 0;
      if (_prefs?.getBool('auth.signed_out') == true || _prefs?.getString('frontend_log_origin') != Constant.baseurl) { _token = ''; _expires = 0; }
      _enabled = _prefs?.getBool('frontend_logs_enabled') ?? true;
      try { final info = await PackageInfo.fromPlatform();
        const source = String.fromEnvironment('APP_SOURCE_REVISION');
        final revision = source.isEmpty ? '' : '.${source.substring(0, min(12, source.length))}';
        final identity = '${info.version}+${info.buildNumber}$revision';
        _version = identity.substring(0, min(40, identity.length)); } catch (_) {}
      final raw = jsonDecode(_prefs?.getString('frontend_log_queue') ?? '[]');
      if (raw is List) {
        _queue.addAll(raw.whereType<Map>().take(capacity).map((e) => Map<String, dynamic>.from(e)));
      }
      _prune();
      _schedule(const Duration(seconds: 5));
    } catch (_) { /* App startup cannot depend on logging. */ }
  }

  Future<void> acceptLogin(dynamic body, {int? expectedRevision}) async {
    try {
      if (body is! Map || body['frontend_logging'] is! Map ||
          (expectedRevision != null && expectedRevision != _generation)) return;
      final generation = _generation;
      await initialize();
      if (_disposed || generation != _generation) return;
      final config = body['frontend_logging'] as Map;
      final token = config['token'];
      if (token is! String || token.isEmpty || config['expires_at'] is! int) return;
      if (_token != token) _queue.clear(); // Never relabel another login's queued errors.
      _token = token;
      _expires = config['expires_at'] as int;
      await _vault.write(key: 'frontend_log_token', value: _token);
      if (generation != _generation) { await _vault.delete(key: 'frontend_log_token'); return; }
      await _prefs?.setInt('frontend_log_expiry', _expires);
      await _prefs?.setString('frontend_log_origin', Constant.baseurl);
      await _persist();
      _schedule(const Duration(seconds: 1));
    } catch (_) {}
  }

  Future<void> clearIdentity() async {
    ++_generation;
    _token = ''; _queue.clear();
    await initialize();
    _token = ''; _expires = 0; _queue.clear();
    delivery.value = const {};
    _timer?.cancel();
    try { await _vault.delete(key: 'frontend_log_token'); } catch (_) { /* Signed-out tombstone prevents reuse. */ }
    await _prefs?.remove('frontend_log_token');
    await _prefs?.remove('frontend_log_expiry');
    await _prefs?.remove('frontend_log_origin');
    await _persist();
  }

  Future<void> setEnabled(bool value) async {
    await initialize(); _enabled = value;
    await _prefs?.setBool('frontend_logs_enabled', value);
    if (!value) { _queue.clear(); delivery.value = const {}; await _persist(); }
  }

  void dispose() { _disposed = true; _timer?.cancel(); _dio.close(force: true); }

  Future<void> record(Map<String, dynamic> event) async {
    try {
      final generation = _generation;
      await initialize();
      if (generation != _generation || _disposed || !_enabled || _token.isEmpty || _expires <= DateTime.now().millisecondsSinceEpoch ~/ 1000) return;
      final safe = <String, dynamic>{
        'event_id': const Uuid().v4(), 'session_id': const Uuid().v4(),
        'action_id': const Uuid().v4(), 'attempt': 1, 'engine': 'frontend',
        'outcome': 'error', 'content_id': 0, 'content_type': 0,
        'app_version': _version, 'platform': kIsWeb ? 'web' : 'android_tv',
        'occurred_at': DateTime.now().toUtc().toIso8601String(),
      };
      for (final key in ['session_id','action_id','attempt','engine','outcome','content_id','content_type','episode_id','startup_ms','error_code','error_detail','recovered_from']) {
        if (event[key] != null) safe[key] = event[key];
      }
      if (safe['error_detail'] is String) safe['error_detail'] = redact(safe['error_detail'] as String);
      _queue.add(safe); _prune(); await _persist();
      if (generation == _generation && !_disposed) _markDelivery(safe['action_id'] as String, ReportDelivery.queued);
    } catch (_) {}
  }

  static String redact(String text) {
    final result = text.replaceAll(RegExp(r'https?://\S+|Bearer\s+\S+|[\w.+-]+@[\w.-]+\.[a-z]{2,}|(?:token|password|secret|authorization|cookie)\s*[:=]\s*\S+|\+?\d[\d -]{8,}\d|[A-Za-z0-9_-]{32,}', caseSensitive: false), '[redacted]');
    return result.substring(0, min(result.length, 500));
  }

  void _prune() {
    final cutoff = DateTime.now().toUtc().subtract(maxAge);
    _queue.removeWhere((e) => (DateTime.tryParse('${e['occurred_at']}') ?? DateTime.fromMillisecondsSinceEpoch(0)).isBefore(cutoff));
    if (_queue.length > capacity) _queue.removeRange(0, _queue.length - capacity);
    while (_queue.isNotEmpty && utf8.encode(jsonEncode(_queue)).length > 1048576) { _queue.removeAt(0); }
  }

  Future<void> _persist() {
    final snapshot = jsonEncode(_queue);
    _writes = _writes.catchError((_) {}).then((_) async { await _prefs?.setString('frontend_log_queue', snapshot); });
    return _writes;
  }

  void _schedule(Duration delay) {
    _timer?.cancel(); if (!_disposed && _enabled && _token.isNotEmpty && _expires > DateTime.now().millisecondsSinceEpoch ~/ 1000) _timer = Timer(delay, flush);
  }

  Future<void> flush() async {
    if (_sending) return;
    _sending = true;
    var delay = const Duration(seconds: 30);
    try {
      _prune();
      if (!_enabled || _queue.isEmpty || _token.isEmpty || _expires <= DateTime.now().millisecondsSinceEpoch ~/ 1000) return;
      final origin = Uri.parse(Constant.baseurl);
      if (origin.scheme != 'https' || origin.userInfo.isNotEmpty) return;
      final token = _token;
      final batch = _queue.take(25).toList();
      final response = await _dio.post('${Constant.baseurl}v1/frontend/events', data: {'events': batch},
        options: Options(followRedirects: false, headers: {'Authorization': 'Bearer $token', 'X-Request-ID': const Uuid().v4()}));
      if (response.statusCode == 202 && response.data is Map &&
          response.data['accepted'] is int && response.data['duplicates'] is int &&
          response.data['accepted'] + response.data['duplicates'] == batch.length && token == _token) {
        final ids = batch.map((e) => e['event_id']).toSet();
        _queue.removeWhere((e) => ids.contains(e['event_id']));
        _failures = 0; await _persist();
        if (token == _token && !_disposed) {
          for (final event in batch) {
            final action = event['action_id'] as String;
            final pending = _queue.any((queued) => queued['action_id'] == action);
            _markDelivery(action, pending ? ReportDelivery.queued : ReportDelivery.received);
          }
        }
      }
    } catch (_) {
      _failures = min(_failures + 1, 6);
      delay = Duration(seconds: min(900, 15 * (1 << _failures)) + Random().nextInt(10));
    } finally { _sending = false; _schedule(delay); }
  }
}
