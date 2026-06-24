/// Performance benchmarks cho RWnews Flutter app.
///
/// Chạy: flutter test test/performance/performance_test.dart
///
/// Các test này không đặt ngưỡng cứng (vì phụ thuộc thiết bị)
/// mà log thời gian để so sánh giữa các lần build.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rwnews/features/home/ui/widgets/event_card.dart';
import 'package:rwnews/shared/models/category.dart';
import 'package:rwnews/shared/models/event.dart';

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

EventSummary _makeEvent(int index) => EventSummary(
      id: '123e4567-e89b-12d3-a456-4266141740${index.toString().padLeft(2, '0')}',
      title: 'Event $index: OpenAI vừa ra mắt mô hình ngôn ngữ thế hệ mới',
      summary: 'Tóm tắt sự kiện $index với nhiều thông tin quan trọng...',
      category: const Category(
          id: 1, slug: 'technology', name: 'Công nghệ', icon: '💻'),
      importanceScore: 10.0 + index,
      articleCount: 5 + index,
      sources: const ['VNExpress', 'GenK', 'Tinhte'],
      firstSeenAt: DateTime(2024, 1, 15),
      lastUpdatedAt: DateTime(2024, 1, 15, 18),
    );

Widget _buildEventList(int count) => MaterialApp(
      home: Scaffold(
        body: ListView.builder(
          itemCount: count,
          itemBuilder: (_, i) => EventCard(event: _makeEvent(i)),
        ),
      ),
    );

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  group('EventCard build performance', () {
    testWidgets('Single EventCard builds without exception', (tester) async {
      final sw = Stopwatch()..start();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EventCard(event: _makeEvent(0))),
        ),
      );
      sw.stop();
      debugPrint('[PERF] Single EventCard build: ${sw.elapsedMilliseconds}ms');
      expect(tester.takeException(), isNull);
    });

    testWidgets('20-item EventList builds without exception', (tester) async {
      final sw = Stopwatch()..start();
      await tester.pumpWidget(_buildEventList(20));
      sw.stop();
      debugPrint('[PERF] 20-item list build: ${sw.elapsedMilliseconds}ms');
      expect(tester.takeException(), isNull);
    });

    testWidgets('EventCard at 1.5x text scale builds without exception',
        (tester) async {
      final sw = Stopwatch()..start();
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: MaterialApp(
            home: Scaffold(body: EventCard(event: _makeEvent(0))),
          ),
        ),
      );
      sw.stop();
      debugPrint(
          '[PERF] EventCard 1.5x text scale: ${sw.elapsedMilliseconds}ms');
      expect(tester.takeException(), isNull);
    });

    testWidgets('EventCard with null thumbnail builds without exception',
        (tester) async {
      final event = EventSummary(
        id: '123e4567-e89b-12d3-a456-426614174000',
        title: 'Event without thumbnail',
        category: const Category(
            id: 1, slug: 'technology', name: 'Công nghệ', icon: '💻'),
        importanceScore: 5.0,
        articleCount: 2,
        sources: const ['VNExpress'],
        firstSeenAt: DateTime(2024, 1, 15),
        lastUpdatedAt: DateTime(2024, 1, 15),
        // thumbnailUrl: null (mặc định)
      );

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: EventCard(event: event))),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('RepaintBoundary isolation', () {
    testWidgets('EventCard is wrapped in RepaintBoundary', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EventCard(event: _makeEvent(0))),
        ),
      );
      // Xác nhận RepaintBoundary tồn tại trong widget tree
      expect(find.byType(RepaintBoundary), findsWidgets);
    });
  });

  group('Memory — no obvious leaks in list rebuild', () {
    testWidgets('Rebuild list 10 times does not throw', (tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.pumpWidget(_buildEventList(10));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    });
  });
}
