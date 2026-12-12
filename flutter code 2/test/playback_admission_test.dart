import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:enjogerere/model/devicesyncmodel.dart';
import 'package:enjogerere/model/playback_admission_message.dart';
import 'package:enjogerere/provider/playerprovider.dart';
import 'package:enjogerere/webservice/apiservices.dart';
class SessionApi extends ApiService {
  final started = <int>[];
  final gates = <Completer<DeviceSyncModel>>[];
  @override
  Future<DeviceSyncModel> addRemoveDeviceWatching(dynamic type) {
    started.add(type as int);
    final gate = Completer<DeviceSyncModel>();
    gates.add(gate);
    return gate.future;
  }
}
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('missing subscription is not labelled a device limit', () {
    expect(PlaybackAdmissionMessage.fromServer('api_msg.please_get_subscription').title,
        'Subscription required');
    expect(PlaybackAdmissionMessage.fromServer('maximum device limit reached').title,
        'Device limit reached');
    expect(PlaybackAdmissionMessage.fromServer('timeout').title, 'Playback unavailable');
  });
  test('release finishes before resume, and a denial never grants playback', () async {
    final api = SessionApi();
    final provider = PlayerProvider(apiService: api);
    addTearDown(provider.dispose);
    final release = provider.addRemoveDevice(2);
    final resume = provider.addRemoveDevice(1);
    await Future<void>.delayed(Duration.zero);
    expect(api.started, [2]);
    api.gates[0].complete(DeviceSyncModel(status: 200));
    await release;
    expect(provider.isDeviceAdded, isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(api.started, [2, 1]);
    api.gates[1].complete(DeviceSyncModel(status: 400, message: 'please_get_subscription'));
    await resume;
    expect(provider.isDeviceAdded, isFalse);
    expect(provider.loading, isFalse);
  });
}
