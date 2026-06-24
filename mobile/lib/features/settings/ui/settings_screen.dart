import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/monitoring/crash_reporting.dart';
import '../../../core/providers/theme_provider.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final themeMode = ref.watch(themeModeProvider);
    final isDark = themeMode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        children: [
          Semantics(
            label: 'Chế độ tối',
            toggled: isDark,
            child: SwitchListTile(
              secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
              title: const Text('Chế độ tối'),
              subtitle: const Text('Bật giao diện tối'),
              value: isDark,
              onChanged: (value) {
                ref.read(themeModeProvider.notifier).state =
                    value ? ThemeMode.dark : ThemeMode.light;
              },
            ),
          ),
          const Divider(),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('RWnews'),
            subtitle: Text('Phiên bản 1.0.0'),
          ),
          if (kDebugMode && CrashReporting.isEnabled)
            Semantics(
              label: 'Gửi test crash Crashlytics',
              button: true,
              child: ListTile(
                leading: const Icon(Icons.bug_report_outlined),
                title: const Text('Test Crashlytics'),
                subtitle: const Text('Chỉ dùng để verify báo cáo crash'),
                onTap: () {
                  CrashReporting.triggerTestCrash();
                },
              ),
            ),
        ],
      ),
    );
  }
}
