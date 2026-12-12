import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:enjogerere/webservice/dioclient.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailOnceAdapter implements HttpClientAdapter {
  int requests = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (++requests == 1) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    return ResponseBody.fromString('ok', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final dio = DioClient.instance.dio;
  late _FailOnceAdapter adapter;

  setUp(() {
    final previous = dio.httpClientAdapter;
    adapter = _FailOnceAdapter();
    dio.httpClientAdapter = adapter;
    addTearDown(() => dio.httpClientAdapter = previous);
  });

  Options retryOnce() => Options(
    responseType: ResponseType.plain,
    extra: {'maxRetries': 1, 'retryDelay': 0},
  );

  test('GET retries once after a transient connection failure', () async {
    final response = await dio.get<String>('/retry-test', options: retryOnce());
    expect(response.data, 'ok');
    expect(adapter.requests, 2);
  });

  test('POST is not replayed after an ambiguous connection failure', () async {
    await expectLater(
      dio.post<String>('/retry-test', options: retryOnce()),
      throwsA(isA<DioException>()),
    );
    expect(adapter.requests, 1);
  });
}
