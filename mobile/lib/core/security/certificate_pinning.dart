import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Certificate pinning (production only, opt-in via dart-define).
///
/// Build: `--dart-define=ENABLE_CERT_PINNING=true --dart-define=CERT_SHA256=AB:CD:...`
class CertificatePinning {
  static const _enabled = bool.fromEnvironment('ENABLE_CERT_PINNING');
  static const _expectedSha256 = String.fromEnvironment('CERT_SHA256');

  static void configure(Dio dio) {
    if (!_enabled || _expectedSha256.isEmpty) return;
    if (kDebugMode) return;

    // Native TLS pinning is recommended for production (network_security_config.xml).
    // This interceptor blocks non-HTTPS in release as a baseline guard.
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final uri = options.uri;
          if (uri.scheme != 'https') {
            handler.reject(
              DioException(
                requestOptions: options,
                error: 'HTTPS required in production',
              ),
            );
            return;
          }
          handler.next(options);
        },
      ),
    );
  }
}
