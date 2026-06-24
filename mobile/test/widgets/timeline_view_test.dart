import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rwnews/features/event_detail/ui/widgets/timeline_view.dart';
import 'package:rwnews/shared/models/timeline_entry.dart';

void main() {
  final singleEntry = TimelineEntry(
    id: '1',
    label: 'First report',
    occurredAt: DateTime(2024, 1, 15, 8),
    article: const TimelineArticle(
      id: 'a1',
      title: 'Bài đầu',
      source: 'VNExpress',
      url: 'https://example.com/1',
    ),
  );

  testWidgets('TimelineView empty state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TimelineView(entries: []))),
    );
    expect(find.text('Chưa có diễn biến'), findsOneWidget);
  });

  testWidgets('TimelineView single entry', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TimelineView(entries: [singleEntry])),
      ),
    );
    expect(find.text('First report'), findsOneWidget);
    expect(find.text('VNExpress'), findsOneWidget);
  });

  testWidgets('TimelineView multiple entries', (tester) async {
    final entries = [
      singleEntry,
      TimelineEntry(
        id: '2',
        label: 'Follow-up',
        occurredAt: DateTime(2024, 1, 15, 12),
      ),
    ];
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: TimelineView(entries: entries))),
    );
    expect(find.text('First report'), findsOneWidget);
    expect(find.text('Follow-up'), findsOneWidget);
  });
}
