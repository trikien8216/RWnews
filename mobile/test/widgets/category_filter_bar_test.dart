import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rwnews/features/home/providers/feed_filter_provider.dart';
import 'package:rwnews/features/home/ui/widgets/category_filter_bar.dart';
import 'package:rwnews/shared/models/category.dart';
import 'package:rwnews/shared/providers/categories_provider.dart';

void main() {
  final categories = [
    const Category(id: 1, slug: 'technology', name: 'Công nghệ', icon: '💻'),
    const Category(id: 2, slug: 'economy', name: 'Kinh tế', icon: '📈'),
  ];

  testWidgets('CategoryFilterBar scroll and select', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          categoriesProvider.overrideWith((ref) async => categories),
        ],
        child: const MaterialApp(home: Scaffold(body: CategoryFilterBar())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tất cả'), findsOneWidget);
    expect(find.textContaining('Công nghệ'), findsOneWidget);

    await tester.tap(find.textContaining('Công nghệ'));
    await tester.pump();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(CategoryFilterBar)),
    );
    expect(
      container.read(feedFilterProvider).categorySlug,
      'technology',
    );

    await tester.drag(find.byType(ListView), const Offset(-200, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tất cả'));
    await tester.pump();
    expect(container.read(feedFilterProvider).categorySlug, isNull);
  });
}
