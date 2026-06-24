import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/flavor.dart';
import 'core/monitoring/crash_reporting.dart';
import 'core/providers/core_providers.dart';

/// Hàm khởi động chung cho mọi flavor.
/// Được gọi từ main_dev.dart / main_prod.dart sau khi FlavorConfig được set.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final flavor = FlavorConfig.instance;

  // Font: tắt runtime fetch trên prod để tránh network call khi cold start
  if (flavor.isProd) {
    GoogleFonts.config.allowRuntimeFetching = false;
  }

  // Hive local cache
  await Hive.initFlutter();
  await Future.wait([
    Hive.openBox<String>('events_feed'),
    Hive.openBox<String>('event_details'),
    Hive.openBox<String>('categories'),
  ]);

  // Crash reporting (chỉ bật trên prod)
  if (flavor.enableCrashReporting) {
    await CrashReporting.init();
  }

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig.fromFlavor(flavor)),
      ],
      child: const RWNewsApp(),
    ),
  );
}
