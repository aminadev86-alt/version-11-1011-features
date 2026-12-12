import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/utils/hive_service.dart';
import 'package:enjogerere/webservice/dioclient.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('Home exposes cached sections before refreshing and keeps them on failure',
      () async {
    final directory = await Directory.systemTemp.createTemp('enjo-home-cache-');
    Hive.init(directory.path);
    addTearDown(() async {
      await HiveService.instance.closeHomeCacheBox();
      await directory.delete(recursive: true);
    });

    final cache = await HiveService.instance.homeCacheBox;
    await cache.put(
      'section_type',
      jsonEncode({
        'status': 200,
        'result': [
          {'id': 3, 'name': 'Cached category'},
        ],
      }),
    );

    final provider = HomeProvider();
    addTearDown(provider.dispose);
    int? cachedSectionId;
    var requestSawCachedType = false;
    final dio = DioClient.instance.dio;
    final interceptor = InterceptorsWrapper(
      onRequest: (request, handler) {
        requestSawCachedType = cachedSectionId == 3;
        handler.resolve(Response(
          requestOptions: request,
          statusCode: 200,
          data: {'status': 503},
        ));
      },
    );
    dio.interceptors.add(interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));

    await provider.getSectionType(
      onCachedSectionType: () {
        cachedSectionId = provider.sectionTypeModel.result?.single.id;
      },
    );

    expect(requestSawCachedType, isTrue);
    expect(provider.sectionTypeModel.result?.single.id, 3);
    expect(provider.loading, isFalse);
  });
}
