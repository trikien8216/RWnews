import 'flavor.dart';

class AppConfig {
  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  const AppConfig._({
    required this.baseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
  });

  /// Tạo từ FlavorConfig — đây là cách khởi tạo chính.
  factory AppConfig.fromFlavor(FlavorConfig flavor) {
    return AppConfig._(
      baseUrl: flavor.resolvedApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
    );
  }

  /// Shortcut dùng FlavorConfig.instance đang chạy.
  factory AppConfig.current() =>
      AppConfig.fromFlavor(FlavorConfig.instance);
}
