import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../core/network/api_exception.dart';

class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.error,
    required this.onRetry,
  });

  final Object error;
  final VoidCallback onRetry;

  Object get _root => _extractApiException(error);

  Object _extractApiException(Object err) {
    if (err is DioException && err.error is ApiException) {
      return err.error as ApiException;
    }
    if (err is ApiException) return err;
    return err;
  }

  String get _message => switch (_root) {
        NetworkException() => 'Không có kết nối internet',
        NotFoundException() => 'Không tìm thấy nội dung',
        ServerException() => 'Lỗi server, vui lòng thử lại',
        _ => 'Đã có lỗi xảy ra',
      };

  IconData get _icon => switch (_root) {
        NetworkException() => Icons.wifi_off_rounded,
        NotFoundException() => Icons.search_off_rounded,
        ServerException() => Icons.cloud_off_rounded,
        _ => Icons.error_outline_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              _message,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 24),
            Semantics(
              label: 'Thử lại',
              button: true,
              child: FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Thử lại'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
