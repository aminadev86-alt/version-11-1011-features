import 'package:dio/dio.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Roman source requests carry the registered device on movies and episodes', () async {
    final requests = <RequestOptions>[];
    final transport = Dio()..interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        requests.add(options);
        handler.resolve(Response(requestOptions: options,
          data: {'status': 200, 'result': [], 'more_page': false}));
      },
    ));
    final oldDevice = Constant.currentDeviceId;
    final oldUser = Constant.userID;
    addTearDown(() { Constant.currentDeviceId = oldDevice; Constant.userID = oldUser; transport.close(); });
    Constant.currentDeviceId = 'registered-tv-fixture';
    Constant.userID = 'fixture-user';
    final api = ApiService(transport: transport);
    await api.contentDetails(1, 1, 123, 0);
    await api.episodeBySeason(2, 3);
    await api.episodeByShortsId(4, 5);
    expect(requests, hasLength(3));
    for (final request in requests) {
      expect(request.uri.origin, 'https://roman.enjogerere.com');
      expect(request.data['device_id'], 'registered-tv-fixture');
      expect(request.data['user_id'], 'fixture-user');
    }
  });
}
