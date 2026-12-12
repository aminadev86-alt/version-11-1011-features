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
        baseUrl: Constant.baseUrl,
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
        options.extra['startTimeMillis'] = DateTime.now().millisecondsSinceEpoch;
        // initialize retry counters if not present
        options.extra.putIfAbsent('retryCount', () => 0);
        debugPrint('DIO → REQUEST → ${options.method} ${options.uri}');
        handler.next(options);
      },
      onResponse: (response, handler) {
        final start = response.requestOptions.extra['startTimeMillis'];
        final duration = start != null
            ? DateTime.now().millisecondsSinceEpoch - (start as int)
            : null;
        debugPrint(
            'DIO ← RESPONSE ← ${response.requestOptions.method} ${response.requestOptions.uri} status:${response.statusCode} duration:${duration}ms');
        handler.next(response);
      },
      onError: (err, handler) async {
        final start = err.requestOptions.extra['startTimeMillis'];
        final duration = start != null
            ? DateTime.now().millisecondsSinceEpoch - (start as int)
            : null;
        debugPrint(
            'DIO !!! ERROR !!! ${err.requestOptions.method} ${err.requestOptions.uri} type:${err.type} duration:${duration}ms message:${err.message}');

        try {
          final reqOptions = err.requestOptions;
          final maxRetries = (reqOptions.extra['maxRetries'] ?? 0) as int;
          var retryCount = (reqOptions.extra['retryCount'] ?? 0) as int;

          // Only retry for transient network/timeouts
          final shouldRetry = (err.type == DioExceptionType.receiveTimeout ||
              err.type == DioExceptionType.connectionError ||
              err.type == DioExceptionType.sendTimeout);

          // Never automatically replay a state-changing request unless the
          // backend guarantees idempotency for the supplied request key.
          // Payment, subscription and download reservation POSTs must not
          // be duplicated after an ambiguous timeout.
          final method = reqOptions.method.toUpperCase();
          final safeMethod = method == 'GET' || method == 'HEAD';
          final idempotencyKey = reqOptions.headers.entries
              .where((entry) =>
                  entry.key.toLowerCase() == 'idempotency-key' &&
                  entry.value is String &&
                  (entry.value as String).trim().isNotEmpty)
              .isNotEmpty;
          final replayAllowed = safeMethod ||
              (idempotencyKey && reqOptions.extra['idempotentRetry'] == true);
          final notCancelled = reqOptions.cancelToken?.isCancelled != true;

          if (shouldRetry && replayAllowed && notCancelled &&
              retryCount < maxRetries) {
            retryCount++;
            reqOptions.extra['retryCount'] = retryCount;

            final baseDelay = (reqOptions.extra['retryDelay'] ?? 1000) as int;
            // exponential backoff with simple jitter
            final delayMs = (baseDelay * (1 << (retryCount - 1))) +
                (DateTime.now().millisecondsSinceEpoch % 300);
            debugPrint(
                'DIO --- RETRY $retryCount/$maxRetries after ${delayMs}ms for ${reqOptions.uri}');
            await Future.delayed(Duration(milliseconds: delayMs));
            if (reqOptions.cancelToken?.isCancelled == true) {
              handler.next(err);
              return;
            }

            try {
              final retryResponse = await dio.fetch(reqOptions);
              handler.resolve(retryResponse);
              return;
            } catch (e) {
              // fallthrough to original error handling
              debugPrint('DIO --- RETRY failed: $e');
            }
          }
        } catch (e) {
          debugPrint('DIO --- Retry interceptor error: $e');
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
