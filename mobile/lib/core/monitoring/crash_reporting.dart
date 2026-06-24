import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Firebase Crashlytics — cần `google-services.json` (Android) / `GoogleService-Info.plist` (iOS).
class CrashReporting {
  static bool _initialized = false;

  static bool get isEnabled => _initialized;

  static Future<void> init() async {
    if (_initialized) return;

    const forceEnable = bool.fromEnvironment('ENABLE_CRASHLYTICS');
    if (!forceEnable && !kReleaseMode) {
      return;
    }

    try {
      await Firebase.initializeApp();
      final crashlytics = FirebaseCrashlytics.instance;

      await crashlytics.setCrashlyticsCollectionEnabled(true);

      FlutterError.onError = crashlytics.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        crashlytics.recordError(error, stack, fatal: true);
        return true;
      };

      _initialized = true;
      if (kDebugMode) {
        debugPrint('[CrashReporting] Firebase Crashlytics ready');
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[CrashReporting] unavailable (add google-services.json): $e');
        debugPrint('$st');
      }
    }
  }

  static Future<void> log(String message) async {
    if (!_initialized) return;
    await FirebaseCrashlytics.instance.log(message);
  }

  static Future<void> recordError(
    Object error,
    StackTrace stack, {
    bool fatal = false,
  }) async {
    if (!_initialized) return;
    await FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal);
  }

  /// Verify pipeline — chỉ gọi từ debug/settings khi Crashlytics đã init.
  static void triggerTestCrash() {
    if (!_initialized) {
      throw StateError(
        'Crashlytics chưa khởi tạo. Thêm google-services.json và build release.',
      );
    }
    FirebaseCrashlytics.instance.crash();
  }
}
