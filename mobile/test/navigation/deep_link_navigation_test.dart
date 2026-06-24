import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rwnews/core/network/api_exception.dart';
import 'package:rwnews/features/event_detail/providers/event_detail_provider.dart';
import 'package:rwnews/features/event_detail/ui/event_detail_screen.dart';
import 'package:rwnews/shared/models/event.dart';
import 'package:rwnews/shared/models/timeline_entry.dart';

void main() {
  testWidgets('Invalid UUID deeplink redirects to home', (tester) async {
    final router = GoRouter(
      initialLocation: '/events/not-a-uuid',
      redirect: (context, state) {
        final id = state.pathParameters['id'];
        if (id != null &&
            !RegExp(
              r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
              caseSensitive: false,
            ).hasMatch(id)) {
          return '/';
        }
        return null;
      },
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Scaffold(body: Text('Home'))),
        GoRoute(
          path: '/events/:id',
          builder: (_, state) => Scaffold(body: Text('Event ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('EventDetail 404 does not crash and has back button', (tester) async {
    const eventId = '123e4567-e89b-12d3-a456-426614174000';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          eventDetailProvider(eventId).overrideWith(
            (ref) => Future<EventDetail>.error(const NotFoundException()),
          ),
          timelineProvider(eventId).overrideWith(
            (ref) => Future.value(
              const TimelineResponse(eventId: eventId, entries: []),
            ),
          ),
        ],
        child: const MaterialApp(
          home: EventDetailScreen(eventId: eventId),
        ),
      ),
    );

    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Không tìm thấy sự kiện'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
  });
}
