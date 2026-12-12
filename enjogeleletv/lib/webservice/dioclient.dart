import 'dart:async';
import '../services/frontend_logs.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart'; // for IOHttpClientAdapter (Dio v5)
import 'package:flutter/foundation.dart';

import '../utils/constant.dart';

class DioClient {
  // Singleton
  static final DioClient instance = DioClient._internal();
  late final Dio dio;

  factory DioClient() => instance;

  DioClient._internal() {
    dio = Dio(
      BaseOptions(
        baseUrl: Constant.baseurl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 60),
        headers: {
          HttpHeaders.contentTypeHeader: 'application/json',
        },
      ),
    );

    // Interceptor to log per-request timings and support simple retries
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.extra['reportingRevision'] = FrontendLogs.instance.identityRevision;
        options.extra['startTimeMillis'] = DateTime.now().millisecondsSinceEpoch;
        // initialize retry counters if not present
        options.extra.putIfAbsent('retryCount', () => 0);
        debugPrint('DIO → REQUEST → ${options.method} ${options.uri.path}');
        handler.next(options);
      },
      onResponse: (response, handler) {
        unawaited(FrontendLogs.instance.acceptLogin(response.data, expectedRevision: response.requestOptions.extra['reportingRevision'] as int?));
        final start = response.requestOptions.extra['startTimeMillis'];
        final duration = start != null
            ? DateTime.now().millisecondsSinceEpoch - (start as int)
            : null;
        debugPrint(
            'DIO ← RESPONSE ← ${response.requestOptions.method} ${response.requestOptions.uri.path} status:${response.statusCode} duration:${duration}ms');
        handler.next(response);
      },
      onError: (err, handler) async {
        final start = err.requestOptions.extra['startTimeMillis'];
        final duration = start != null
            ? DateTime.now().millisecondsSinceEpoch - (start as int)
            : null;
        debugPrint(
            'DIO !!! ERROR !!! ${err.requestOptions.method} ${err.requestOptions.uri.path} type:${err.type} duration:${duration}ms');

        try {
          final reqOptions = err.requestOptions;
          final maxRetries = (reqOptions.extra['maxRetries'] ?? 0) as int;
          var retryCount = (reqOptions.extra['retryCount'] ?? 0) as int;

          // Only retry for transient network/timeouts
          final shouldRetry = (err.type == DioExceptionType.receiveTimeout ||
              err.type == DioExceptionType.connectionError ||
              err.type == DioExceptionType.sendTimeout);

          if (shouldRetry && retryCount < maxRetries) {
            retryCount++;
            reqOptions.extra['retryCount'] = retryCount;

            final baseDelay = (reqOptions.extra['retryDelay'] ?? 1000) as int;
            // exponential backoff with simple jitter
            final delayMs = (baseDelay * (1 << (retryCount - 1))) +
                (DateTime.now().millisecondsSinceEpoch % 300);
            debugPrint(
                'DIO --- RETRY $retryCount/$maxRetries after ${delayMs}ms for ${reqOptions.uri.path}');
            await Future.delayed(Duration(milliseconds: delayMs));

            try {
              final retryResponse = await dio.fetch(reqOptions);
              handler.resolve(retryResponse);
              return;
            } catch (e) {
              // fallthrough to original error handling
              debugPrint('DIO --- Retry failed');
            }
          }
        } catch (e) {
          debugPrint('DIO --- Retry unavailable');
        }

        handler.next(err);
      },
    ));

    // Keep-alive, connection pool (mobile/desktop). Browser handles this on web.
    if (!kIsWeb) {
      final adapter = dio.httpClientAdapter as IOHttpClientAdapter;
      // ignore: deprecated_member_use
      adapter.onHttpClientCreate = (HttpClient client) {
        client.idleTimeout = const Duration(seconds: 30);
        client.connectionTimeout = const Duration(seconds: 15);
        client.maxConnectionsPerHost = 8;
        return client;
      };
    }
  }

  /// Call this when your token changes
  void setAuthToken(String? token) {
    if (token == null || token.isEmpty) {
      dio.options.headers.remove(HttpHeaders.authorizationHeader);
    } else {
      dio.options.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    }
  }

  /// If you need to set/override any header at runtime
  void setHeader(String key, String? value) {
    if (value == null) {
      dio.options.headers.remove(key);
    } else {
      dio.options.headers[key] = value;
    }
  }
}

