/// Fallback entry point — dùng khi chạy `flutter run` không chỉ định flavor.
/// IDE (VS Code / Android Studio) sẽ dùng file này mặc định.
///
/// Để chạy đúng flavor:
///   flutter run --flavor dev -t lib/main_dev.dart
///   flutter run --flavor prod -t lib/main_prod.dart
library;

import 'core/config/flavor.dart';
import 'bootstrap.dart';

void main() {
  FlavorConfig.configure(FlavorConfig.dev);
  bootstrap();
}
