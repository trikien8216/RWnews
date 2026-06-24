import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rwnews/features/home/ui/widgets/event_card.dart';
import 'package:rwnews/shared/models/category.dart';
import 'package:rwnews/shared/models/event.dart';

void main() {
  final fullEvent = EventSummary(
    id: '123e4567-e89b-12d3-a456-426614174000',
    title: 'OpenAI releases GPT-6',
    summary: 'Summary text',
    category: const Category(id: 1, slug: 'technology', name: 'Công nghệ', icon: '💻'),
    importanceScore: 42.5,
    articleCount: 12,
    sources: ['VNExpress', 'GenK', 'Tinhte', 'CafeF'],
    thumbnailUrl: 'https://example.com/img.jpg',
    firstSeenAt: DateTime(2024, 1, 15, 8),
    lastUpdatedAt: DateTime(2024, 1, 15, 18),
  );

  testWidgets('EventCard renders with full data', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EventCard(event: fullEvent)),
      ),
    );
    expect(find.text('OpenAI releases GPT-6'), findsOneWidget);
    expect(find.text('+1 more'), findsOneWidget);
  });

  testWidgets('EventCard renders without thumbnail', (tester) async {
    final noThumb = EventSummary(
      id: fullEvent.id,
      title: fullEvent.title,
      category: fullEvent.category,
      importanceScore: fullEvent.importanceScore,
      articleCount: fullEvent.articleCount,
      sources: fullEvent.sources,
      firstSeenAt: fullEvent.firstSeenAt,
      lastUpdatedAt: fullEvent.lastUpdatedAt,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: EventCard(event: noThumb)),
      ),
    );
    expect(find.byType(Icon), findsWidgets);
  });
}
