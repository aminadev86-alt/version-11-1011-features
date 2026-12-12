import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:enjogerere/services/frontend_logs.dart';

class CaptureAdapter implements HttpClientAdapter {
  final List<Map<String, dynamic>> requests = [];
  bool offline = false, acknowledge = true;
  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (offline) throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
    expect(options.followRedirects, isFalse);
    requests.add(Map<String, dynamic>.from(options.data as Map));
    return ResponseBody.fromString(jsonEncode({'accepted': acknowledge ? (options.data['events'] as List).length : 0, 'duplicates': 0}),202,headers:{Headers.contentTypeHeader:['application/json']});
  }
  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CaptureAdapter adapter;
  late FrontendLogs logs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(appName:'Test',packageName:'test.app',version:'1.2.3',buildNumber:'1',buildSignature:'');
    adapter=CaptureAdapter();
    logs=FrontendLogs.forTesting(Dio()..httpClientAdapter=adapter);
    await logs.initialize();
    await logs.acceptLogin({'frontend_logging':{'token':'scoped-test-grant','expires_at':DateTime.now().millisecondsSinceEpoch ~/ 1000+3600}});
  });
  tearDown(() { logs.dispose(); });

  test('offline events persist and drain after recovery without changing event IDs',() async {
    await logs.record({'error_code':'decoder_failure','error_detail':'https://private.example/movie?secret=abc password=secret person@example.com','authorization':'never-store'});
    final prefs=await SharedPreferences.getInstance();
    final before=jsonDecode(prefs.getString('frontend_log_queue')!) as List;
    expect(before.single['error_detail'],isNot(contains('private.example')));
    expect(before.single['error_detail'],isNot(contains('person@example.com')));
    expect(before.single.containsKey('authorization'),isFalse);
    adapter.offline=true;await logs.flush();
    expect(jsonDecode(prefs.getString('frontend_log_queue')!),hasLength(1));
    adapter.offline=false;await logs.flush();
    expect((adapter.requests.single['events'] as List).single['event_id'],before.single['event_id']);
    expect((adapter.requests.single['events'] as List).single['app_version'], '1.2.3+1');
    expect(jsonDecode(prefs.getString('frontend_log_queue')!),isEmpty);
  });
  test('queue stays capped and batches never exceed 25',() async {
    for(var i=0;i<205;i++){await logs.record({'error_code':'error_$i'});}
    final prefs=await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('frontend_log_queue')!),hasLength(200));
    await logs.flush();
    expect(adapter.requests.single['events'],hasLength(25));
    expect(jsonDecode(prefs.getString('frontend_log_queue')!),hasLength(175));
  });
  test('opt out and logout clear queued events and credentials',() async {
    await logs.record({'error_code':'before_optout'});
    await logs.setEnabled(false);
    await logs.record({'error_code':'after_optout'});
    await logs.flush();expect(adapter.requests,isEmpty);
    await logs.clearIdentity();
    final prefs=await SharedPreferences.getInstance();
    expect(prefs.getString('frontend_log_token'),isNull);
    expect(jsonDecode(prefs.getString('frontend_log_queue')!),isEmpty);
  });
  test('an in-flight pre-logout response cannot restore reporting access', () async {
    final revision = logs.identityRevision;
    await logs.clearIdentity();
    await logs.acceptLogin({'frontend_logging': {'token': 'stale-grant',
      'expires_at': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600}}, expectedRevision: revision);
    await logs.record({'error_code': 'AFTER_LOGOUT'});
    await logs.flush(); expect(adapter.requests, isEmpty);
  });

  test('acknowledging an older batch cannot mark a pending attempt received', () async {
    for (var i = 0; i < 26; i++) {
      await logs.record({'action_id': 'shared-attempt', 'error_code': 'DECODER_FAILED'});
    }
    await logs.flush();
    expect(logs.delivery.value['shared-attempt'], ReportDelivery.queued);
    await logs.flush();
    expect(logs.delivery.value['shared-attempt'], ReportDelivery.received);
  });

  test('support receipt requires acknowledgement of the complete batch', () async {
    await logs.record({'action_id': 'attempt-fixture', 'error_code': 'DECODER_FAILED'});
    expect(logs.delivery.value['attempt-fixture'], ReportDelivery.queued);
    adapter.acknowledge = false; await logs.flush();
    expect(logs.delivery.value['attempt-fixture'], ReportDelivery.queued);
    adapter.acknowledge = true; await logs.flush();
    expect(logs.delivery.value['attempt-fixture'], ReportDelivery.received);
    await logs.clearIdentity(); expect(logs.delivery.value, isEmpty);
  });

  test('partial acknowledgements retain stable events for deduplicated replay', () async {
    await logs.record({'error_code': 'DECODER_FAILED'});
    adapter.acknowledge = false; await logs.flush();
    final prefs = await SharedPreferences.getInstance();
    expect(jsonDecode(prefs.getString('frontend_log_queue')!), hasLength(1));
    adapter.acknowledge = true; await logs.flush();
    expect(jsonDecode(prefs.getString('frontend_log_queue')!), isEmpty);
    expect((adapter.requests.first['events'] as List).single['event_id'],
      (adapter.requests.last['events'] as List).single['event_id']);
  });

}
