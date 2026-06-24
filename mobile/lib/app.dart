import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/flavor.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/theme_provider.dart';
import 'shared/widgets/env_banner.dart';

class RWNewsApp extends ConsumerWidget {
  const RWNewsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);
    final flavor = FlavorConfig.instance;

    return MaterialApp.router(
      title: flavor.appName,
      theme: AppTheme.light(useBundledFont: flavor.isDev),
      darkTheme: AppTheme.dark(useBundledFont: flavor.isDev),
      themeMode: themeMode,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final clamped = MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.5,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
        // DEV banner: hiển thị góc trên bên phải, tự ẩn trên PROD
        return EnvBanner(child: clamped);
      },
    );
  }
}
