import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rwnews/app.dart';

void main() {
  testWidgets('RWNewsApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: RWNewsApp()),
    );
    expect(find.text('RWnews'), findsOneWidget);
  });
}
