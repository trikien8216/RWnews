import 'package:flutter/material.dart';

import '../../core/config/flavor.dart';

/// Banner nhỏ hiển thị ở góc trên bên phải khi chạy môi trường DEV.
/// Tự động ẩn trên PROD.
///
/// Dùng như một wrapper:
/// ```dart
/// EnvBanner(child: child)
/// ```
class EnvBanner extends StatelessWidget {
  const EnvBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final config = FlavorConfig.instance;
    if (!config.showEnvBanner) return child;

    return Stack(
      children: [
        child,
        Positioned(
          top: MediaQuery.of(context).padding.top + 4,
          right: 8,
          child: IgnorePointer(
            child: _BannerChip(label: config.flavor.name.toUpperCase()),
          ),
        ),
      ],
    );
  }
}

class _BannerChip extends StatelessWidget {
  const _BannerChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.orange.shade700,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}
