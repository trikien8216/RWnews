import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rwnews/core/network/api_exception.dart';
import 'package:rwnews/shared/widgets/error_view.dart';

void main() {
  testWidgets('ErrorView shows network message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const NetworkException('timeout'),
            onRetry: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('kết nối'), findsOneWidget);
  });

  testWidgets('ErrorView shows server message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ErrorView(
            error: const ServerException(statusCode: 500, code: 'ERR'),
            onRetry: () {},
          ),
        ),
      ),
    );
    expect(find.textContaining('Lỗi server'), findsOneWidget);
  });
}
