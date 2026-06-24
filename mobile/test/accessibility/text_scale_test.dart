import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rwnews/features/home/ui/widgets/event_card.dart';
import 'package:rwnews/shared/models/category.dart';
import 'package:rwnews/shared/models/event.dart';

void main() {
  testWidgets('EventCard layout at 1.5x text scale', (tester) async {
    final event = EventSummary(
      id: '123e4567-e89b-12d3-a456-426614174000',
      title: 'Tiêu đề rất dài ' * 8,
      summary: 'Tóm tắt ' * 20,
      category: const Category(id: 1, slug: 'technology', name: 'Công nghệ', icon: '💻'),
      importanceScore: 10,
      articleCount: 5,
      sources: ['VNExpress', 'GenK', 'Tinhte'],
      firstSeenAt: DateTime(2024, 1, 15),
      lastUpdatedAt: DateTime(2024, 1, 15, 18),
    );

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: MaterialApp(home: Scaffold(body: EventCard(event: event))),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(EventCard), findsOneWidget);
  });
}
