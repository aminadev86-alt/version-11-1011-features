import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:enjogerere/luna/client.dart';
import 'package:enjogerere/luna/adapters.dart';
import 'package:enjogerere/model/searchmodel.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere_playback/enjogerere_playback.dart';
import 'package:flutter_test/flutter_test.dart';

class Vault implements LunaVault {
  String? value;
  @override Future<String?> read() async => value;
  @override Future<void> write(String s) async { value = s; }
  @override Future<void> clear() async { value = null; }
}
class Wire implements HttpClientAdapter {
  final FutureOr<({int code, Map<String, dynamic> body})> Function(RequestOptions) respond;
  Wire(this.respond);
  @override void close({bool force = false}) {}
  @override Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? cancel) async {
    final r = await respond(o);
    return ResponseBody.fromString(jsonEncode(r.body), r.code,
      headers: {Headers.contentTypeHeader: ['application/json']});
  }
}
Map<String, dynamic> token(String char) => {'schema_version': 1, 'device_id': 'device-one',
  'access_token': char * 64, 'refresh_token': char.toUpperCase() * 64, 'expires_in': 1800};

void main() {
  tearDown(() => Constant.userID = null);
  test('Luna rejects insecure or credential-bearing API bases', () {
    for (final base in ['http://example.invalid/', 'https://user:pass@example.invalid/', 'https://example.invalid/api?x=1']) {
      expect(() => LunaClient(baseUrl: base), throwsArgumentError);
    }
  });
  test('bearer login verifies account, isolates identity and clears password', () async {
    final vault = Vault();
    final dio = Dio();
    final requests = <RequestOptions>[];
    dio.httpClientAdapter = Wire((o) {
      requests.add(o);
      return (code: 200, body: o.uri.path.endsWith('auth/login') ? token('a') :
        {'schema_version': 1, 'profile': {'id': 7, 'name': 'Test'}});
    });
    final c = LunaClient(transport: dio, storage: vault);
    expect(await c.login('test@example.invalid', 'never-save-me'), 7);
    Constant.userID = '7';
    expect(c.signedIn, isTrue);
    expect(vault.value, isNot(contains('never-save-me')));
    await c.request('GET', 'profile');
    expect(requests.last.headers['Authorization'], 'Bearer ${'a' * 64}');
    expect(requests.last.headers.containsKey('Api-Token'), isFalse);
    expect(requests.last.queryParameters.containsKey('user_id'), isFalse);
    Constant.userID = '8';
    expect(c.signedIn, isFalse);
    await expectLater(c.request('GET', 'profile'), throwsA(isA<LunaFailure>()));
  });
  test('two simultaneous 401s rotate once and retry without identity spoofing', () async {
    final dio = Dio(); final vault = Vault(); var refreshes = 0;
    dio.httpClientAdapter = Wire((o) async {
      if (o.uri.path.endsWith('auth/login')) return (code: 200, body: token('a'));
      if (o.uri.path.endsWith('auth/refresh')) {
        refreshes++; await Future<void>.delayed(const Duration(milliseconds: 10));
        return (code: 200, body: token('b'));
      }
      if (o.uri.path.endsWith('/search') && o.headers['Authorization'] == 'Bearer ${'a' * 64}') {
        return (code: 401, body: {'schema_version': 1});
      }
      return (code: 200, body: {'schema_version': 1, 'profile': {'id': 7}});
    });
    final c = LunaClient(transport: dio, storage: vault);
    await c.login('test@example.invalid', 'password'); Constant.userID = '7';
    await Future.wait([c.request('POST', 'search'), c.request('POST', 'search')]);
    expect(refreshes, 1);
  });
  test('failure messages never expose response text or tokens', () async {
    final dio = Dio()..httpClientAdapter = Wire((o) =>
      (code: 404, body: {'error': 'password secret https://signed.invalid/token'}));
    final c = LunaClient(transport: dio, storage: Vault());
    await expectLater(c.login('x@y.invalid', 'password'), throwsA(
      isA<LunaFailure>().having((e) => e.message, 'safe message', 'Service is unavailable. Please try again later.')));
  });
  test('layout adapter preserves order and routes mixed types by card', () {
    final m = lunaLayout({'schema_version': 1, 'current_page': 1, 'more_page': false,
      'shelves': [
        {'id': 9, 'name': 'First', 'screen_layout': 'landscape', 'items': [
          {'id': 2, 'name': 'Show', 'video_type': 2, 'type_id': 1}]},
        {'id': 1, 'name': 'Last', 'screen_layout': 'portrait', 'items': []}]});
    expect(m.result!.map((r) => r.id), [9, 1]);
    expect(m.result!.first.videoType, Constant.continueWatchType);
    expect(m.result!.first.data!.first.videoType, 2);
  });
  test('backend numeric player offer accepts only secure current renditions', () {
    final raw = {'schema_version': 1, 'config_version': 1, 'primary_engine': 'video_player',
      'position_unit': 'milliseconds', 'position_ms': 23000, 'profile': 'conservative',
      'expires_at': DateTime.now().toUtc().add(const Duration(minutes: 5)).toIso8601String(),
      'sources': [{'quality': 320, 'url': 'https://example.invalid/a.mp4'}]};
    expect(LunaPlayerOffer.parse(raw).position.inMilliseconds, 23000);
    expect(LunaPlayerOffer.parse(raw).initialSource().uri.scheme, 'https');
    expect(() => LunaPlayerOffer.parse({...raw, 'schema_version': '1.0'}), throwsFormatException);
  });
  test('search format remains the UI SearchModel contract', () {
    final m = SearchModel.fromJson({'schema_version': 1, 'status': 200, 'current_page': 1,
      'more_page': false, 'result': [{'id': 4, 'name': 'Film', 'video_type': 1,
        'tv_ui': {'vj_name': 'VJ Junior'}}]});
    expect(m.result!.single.tvMetadata.vjName, 'VJ Junior');
  });
  test('logout clears credentials and returns before a stalled revoke request', () async {
    final pending = Completer<({int code, Map<String, dynamic> body})>();
    final vault = Vault();
    final dio = Dio()..httpClientAdapter = Wire((o) {
      if (o.uri.path.endsWith('auth/revoke')) return pending.future;
      return (code: 200, body: o.uri.path.endsWith('auth/login')
          ? token('a') : {'schema_version': 1, 'profile': {'id': 7}});
    });
    final client = LunaClient(transport: dio, storage: vault);
    await client.login('test@example.invalid', 'password');
    Constant.userID = '7';
    await client.logout().timeout(const Duration(milliseconds: 100));
    expect(vault.value, isNull);
    expect(client.signedIn, isFalse);
    pending.complete((code: 200, body: {'schema_version': 1}));
  });

}

