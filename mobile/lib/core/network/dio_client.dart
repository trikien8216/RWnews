import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../security/certificate_pinning.dart';
import 'api_exception.dart';

class DioClient {
  static Dio create(AppConfig config) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.baseUrl,
        connectTimeout: config.connectTimeout,
        receiveTimeout: config.receiveTimeout,
        headers: {'Content-Type': 'application/json'},
      ),
    );

    CertificatePinning.configure(dio);

    dio.interceptors.addAll([
      if (kDebugMode) _DebugLoggingInterceptor(),
      _ErrorInterceptor(),
    ]);

    return dio;
  }
}

/// Chỉ log trong debug — không log token/header nhạy cảm trên production.
class _DebugLoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    debugPrint('[HTTP] ${options.method} ${options.uri}');
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint('[HTTP] error ${err.response?.statusCode} ${err.requestOptions.path}');
    handler.next(err);
  }
}

class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final exception = switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.connectionError =>
        const NetworkException('Connection timeout'),
      DioExceptionType.badResponse => _mapResponse(err.response),
      _ => NetworkException(err.message ?? 'Unknown error'),
    };

    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        error: exception,
      ),
    );
  }

  ApiException _mapResponse(Response<dynamic>? response) {
    if (response?.statusCode == 404) return const NotFoundException();
    final data = response?.data;
    var code = 'UNKNOWN';
    if (data is Map<String, dynamic>) {
      final error = data['error'];
      if (error is Map<String, dynamic>) {
        code = error['code'] as String? ?? 'UNKNOWN';
      }
    }
    return ServerException(
      statusCode: response?.statusCode ?? 0,
      code: code,
    );
  }
}
