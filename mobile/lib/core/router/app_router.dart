import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/event_detail/ui/event_detail_screen.dart';
import '../../features/home/ui/home_scaffold.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/search/ui/search_screen.dart';
import '../../features/settings/ui/settings_screen.dart';
import '../../shared/models/event.dart';
import '../utils/uuid_validator.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return HomeScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                name: 'search',
                builder: (context, state) => const SearchScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/settings',
                name: 'settings',
                builder: (context, state) => const SettingsScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/events/:id',
        name: 'event_detail',
        parentNavigatorKey: rootNavigatorKey,
        redirect: (context, state) {
          final id = state.pathParameters['id'];
          if (id != null && !isValidUuid(id)) {
            return '/';
          }
          return null;
        },
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final preview = state.extra as EventSummary?;
          return EventDetailScreen(eventId: id, preview: preview);
        },
      ),
    ],
  );
});
