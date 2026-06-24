/// Flavor configuration — single source of truth cho mọi giá trị
/// thay đổi theo môi trường.
///
/// Được khởi tạo **một lần duy nhất** trong entry point (main_dev / main_prod)
/// trước khi runApp() được gọi.
library;

enum Flavor { dev, prod }

class FlavorConfig {
  final Flavor flavor;
  final String appName;
  final String apiBaseUrl;
  final bool enableNetworkLogging;
  final bool enableCrashReporting;
  final bool showEnvBanner;

  const FlavorConfig._({
    required this.flavor,
    required this.appName,
    required this.apiBaseUrl,
    required this.enableNetworkLogging,
    required this.enableCrashReporting,
    required this.showEnvBanner,
  });

  // -------------------------------------------------------------------------
  // Preset instances
  // -------------------------------------------------------------------------

  static const dev = FlavorConfig._(
    flavor: Flavor.dev,
    appName: 'RWnews Dev',
    apiBaseUrl: 'http://10.0.2.2:8000/api/v1',
    enableNetworkLogging: true,
    enableCrashReporting: false,
    showEnvBanner: true,
  );

  static const prod = FlavorConfig._(
    flavor: Flavor.prod,
    appName: 'RWnews',
    apiBaseUrl: 'https://api.rwnews.app/api/v1',
    enableNetworkLogging: false,
    enableCrashReporting: true,
    showEnvBanner: false,
  );

  // -------------------------------------------------------------------------
  // Singleton accessor
  // -------------------------------------------------------------------------

  static FlavorConfig? _instance;

  /// Đặt flavor hiện tại — chỉ gọi từ entry point.
  static void configure(FlavorConfig config) {
    assert(_instance == null, 'FlavorConfig.configure() chỉ được gọi một lần');
    _instance = config;
  }

  /// Truy cập flavor đang chạy.
  static FlavorConfig get instance {
    assert(_instance != null,
        'FlavorConfig chưa được khởi tạo. Gọi configure() trong main entry point.');
    return _instance!;
  }

  // -------------------------------------------------------------------------
  // Helpers
  // -------------------------------------------------------------------------

  bool get isDev => flavor == Flavor.dev;
  bool get isProd => flavor == Flavor.prod;

  /// Cho phép override API URL qua --dart-define=API_BASE_URL=... khi cần
  /// trỏ sang server cụ thể mà không đổi flavor.
  String get resolvedApiBaseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    return override.isNotEmpty ? override : apiBaseUrl;
  }

  @override
  String toString() => 'FlavorConfig(${flavor.name}, $apiBaseUrl)';
}
