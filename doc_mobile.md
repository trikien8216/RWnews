# RWnews — Flutter Mobile Technical Documentation

## Stack

| Layer            | Package              | Version |
| ---------------- | -------------------- | ------- |
| Framework        | Flutter              | 3.22+   |
| State Management | flutter_riverpod     | 2.x     |
| Routing          | go_router            | 13.x    |
| Networking       | dio                  | 5.x     |
| Local Cache      | hive_flutter         | 2.x     |
| JSON             | freezed + json_serializable | latest |
| DI               | riverpod (built-in)  |         |
| Fonts            | google_fonts         |         |
| Image            | cached_network_image |         |
| Date             | intl                 |         |

---

## 1. Project Structure

```
lib/
├── main.dart
├── app.dart                        # MaterialApp.router + theme
│
├── core/
│   ├── config/
│   │   └── app_config.dart         # Base URL, timeouts, env
│   ├── network/
│   │   ├── dio_client.dart         # Dio singleton + interceptors
│   │   └── api_exception.dart      # Error mapping
│   ├── router/
│   │   └── app_router.dart         # go_router config
│   ├── theme/
│   │   ├── app_theme.dart          # Light + Dark theme
│   │   ├── app_colors.dart
│   │   └── app_typography.dart
│   └── utils/
│       ├── date_formatter.dart
│       └── string_utils.dart
│
├── shared/
│   ├── models/                     # Shared domain models
│   │   ├── event.dart
│   │   ├── article.dart
│   │   ├── category.dart
│   │   └── timeline_entry.dart
│   ├── widgets/
│   │   ├── error_view.dart
│   │   ├── loading_shimmer.dart
│   │   ├── source_chip.dart
│   │   └── category_badge.dart
│   └── providers/
│       └── categories_provider.dart
│
└── features/
    ├── home/
    │   ├── data/
    │   │   ├── event_repository.dart
    │   │   └── event_api.dart
    │   ├── providers/
    │   │   ├── feed_provider.dart
    │   │   └── feed_filter_provider.dart
    │   └── ui/
    │       ├── home_screen.dart
    │       ├── widgets/
    │       │   ├── event_card.dart
    │       │   ├── category_filter_bar.dart
    │       │   └── period_tab_bar.dart
    │       └── home_scaffold.dart
    │
    ├── event_detail/
    │   ├── data/
    │   │   └── event_detail_repository.dart
    │   ├── providers/
    │   │   ├── event_detail_provider.dart
    │   │   └── timeline_provider.dart
    │   └── ui/
    │       ├── event_detail_screen.dart
    │       └── widgets/
    │           ├── event_header.dart
    │           ├── timeline_view.dart
    │           ├── article_list_item.dart
    │           ├── source_breakdown.dart
    │           └── related_events_row.dart
    │
    ├── search/
    │   ├── providers/
    │   │   └── search_provider.dart
    │   └── ui/
    │       ├── search_screen.dart
    │       └── widgets/
    │           └── search_result_item.dart
    │
    └── settings/
        └── ui/
            └── settings_screen.dart
```

---

## 2. Routing

### app_router.dart

```dart
final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    ShellRoute(
      builder: (context, state, child) => HomeScaffold(child: child),
      routes: [
        GoRoute(
          path: '/',
          name: 'home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/search',
          name: 'search',
          builder: (context, state) => const SearchScreen(),
        ),
        GoRoute(
          path: '/settings',
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/events/:id',
      name: 'event_detail',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        // extra có thể carry EventSummary để hiển thị ngay, tránh loading trắng
        final preview = state.extra as EventSummary?;
        return EventDetailScreen(eventId: id, preview: preview);
      },
    ),
  ],
);
```

**Lưu ý:** Truyền `extra: eventSummary` khi navigate từ card → detail screen sẽ hiển thị title/thumbnail ngay lập tức trước khi API trả về.

---

## 3. Network Layer

### dio_client.dart

```dart
class DioClient {
  static Dio create(AppConfig config) {
    final dio = Dio(BaseOptions(
      baseUrl: config.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ));

    dio.interceptors.addAll([
      _LoggingInterceptor(),
      _ErrorInterceptor(),
      _CacheInterceptor(),        // optional: local cache headers
    ]);

    return dio;
  }
}
```

### api_exception.dart

```dart
sealed class ApiException implements Exception {
  const ApiException();
}

class NetworkException extends ApiException {
  final String message;
  const NetworkException(this.message);
}

class ServerException extends ApiException {
  final int statusCode;
  final String code;
  const ServerException({required this.statusCode, required this.code});
}

class NotFoundException extends ApiException {
  const NotFoundException();
}
```

### _ErrorInterceptor — ánh xạ DioException → ApiException

```dart
class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final exception = switch (err.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.receiveTimeout    => const NetworkException('Connection timeout'),
      DioExceptionType.badResponse       => _mapResponse(err.response),
      _                                  => NetworkException(err.message ?? 'Unknown error'),
    };
    handler.reject(DioException(
      requestOptions: err.requestOptions,
      error: exception,
    ));
  }

  ApiException _mapResponse(Response? response) {
    if (response?.statusCode == 404) return const NotFoundException();
    final code = response?.data?['error']?['code'] ?? 'UNKNOWN';
    return ServerException(statusCode: response?.statusCode ?? 0, code: code);
  }
}
```

---

## 4. Domain Models

### event.dart (freezed)

```dart
@freezed
class EventSummary with _$EventSummary {
  const factory EventSummary({
    required String id,
    required String title,
    String? summary,
    required Category category,
    required double importanceScore,
    required int articleCount,
    required List<String> sources,
    String? thumbnailUrl,
    required DateTime firstSeenAt,
    required DateTime lastUpdatedAt,
  }) = _EventSummary;

  factory EventSummary.fromJson(Map<String, dynamic> json) =>
      _$EventSummaryFromJson(json);
}

@freezed
class EventDetail with _$EventDetail {
  const factory EventDetail({
    required String id,
    required String title,
    String? summary,
    required Category category,
    required double importanceScore,
    required int articleCount,
    required DateTime firstSeenAt,
    required DateTime lastUpdatedAt,
    required List<Article> articles,
    required List<SourceBreakdown> sources,
    required List<EventSummary> relatedEvents,
  }) = _EventDetail;

  factory EventDetail.fromJson(Map<String, dynamic> json) =>
      _$EventDetailFromJson(json);
}
```

---

## 5. State Management (Riverpod)

### Providers hierarchy

```
dioClientProvider (singleton)
    └── eventApiProvider (singleton)
            └── eventRepositoryProvider (singleton)
                    ├── feedProvider (AutoDispose + family)
                    ├── eventDetailProvider (AutoDispose + family)
                    └── timelineProvider (AutoDispose + family)

feedFilterProvider (StateNotifier)          ← selected category & period
searchQueryProvider (StateProvider<String>)
searchResultsProvider (AutoDispose)         ← debounced
```

### feed_provider.dart

```dart
@riverpod
Future<PaginatedResult<EventSummary>> feed(
  FeedRef ref, {
  String? category,
  String period = 'today',
  int page = 1,
}) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getFeed(category: category, period: period, page: page);
}
```

### feed_filter_provider.dart

```dart
@freezed
class FeedFilter with _$FeedFilter {
  const factory FeedFilter({
    @Default(null) String? categorySlug,
    @Default('today') String period,
  }) = _FeedFilter;
}

@riverpod
class FeedFilterNotifier extends _$FeedFilterNotifier {
  @override
  FeedFilter build() => const FeedFilter();

  void setCategory(String? slug) =>
      state = state.copyWith(categorySlug: slug);

  void setPeriod(String period) =>
      state = state.copyWith(period: period);
}
```

### search_provider.dart — debounce

```dart
@riverpod
class SearchQuery extends _$SearchQuery {
  @override
  String build() => '';

  void update(String q) => state = q;
}

@riverpod
Future<List<EventSummary>> searchResults(SearchResultsRef ref) async {
  final q = ref.watch(searchQueryProvider);
  if (q.trim().length < 2) return [];

  // debounce 400ms
  await Future.delayed(const Duration(milliseconds: 400));
  ref.keepAlive();  // giữ cache khi navigate back

  final repo = ref.watch(eventRepositoryProvider);
  return repo.search(q);
}
```

---

## 6. Feature: Home Screen

### Màn hình chính hiển thị

```
AppBar (logo + search icon + settings icon)
│
├── CategoryFilterBar (horizontal scroll)
│     [All] [💻 Công nghệ] [📈 Kinh tế] [🎮 Gaming] ...
│
├── PeriodTabBar
│     [Today] [This Week] [Trending]
│
└── EventList (sliver list)
      └── EventCard × N
            ├── Thumbnail
            ├── Category badge
            ├── Title (2 lines max)
            ├── Summary (3 lines max)
            ├── Source chips (tối đa 3, sau đó "+N more")
            └── "X bài • Y giờ trước"
```

### EventCard — tap behavior

```dart
onTap: () => context.goNamed(
  'event_detail',
  pathParameters: {'id': event.id},
  extra: event,   // truyền preview để tránh blank screen
),
```

### Infinite scroll

Dùng `ScrollController` + `NotificationListener<ScrollNotification>`:
- Khi scroll đến 80% cuối list → gọi `ref.read(feedProvider(...).notifier).loadMore()`
- Hiển thị `CircularProgressIndicator` nhỏ ở cuối list khi đang load

---

## 7. Feature: Event Detail Screen

### Layout

```
SliverAppBar (expandedHeight: 220, thumbnail background)
  └── Title overlay (bottom)

SliverList:
  ├── EventHeader (summary, article_count, date range)
  ├── SourceBreakdownRow (horizontal chips)
  ├── Section: "Diễn biến" → TimelineView
  ├── Section: "Bài viết liên quan" → ArticleList
  └── Section: "Sự kiện liên quan" → RelatedEventsRow
```

### TimelineView

```dart
class TimelineView extends StatelessWidget {
  final List<TimelineEntry> entries;

  Widget build(BuildContext context) {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const _TimelineLine(),
      itemBuilder: (_, i) => _TimelineItem(entry: entries[i]),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  // Layout: [dot] [time] [label + source chip]
  // Tap → mở URL bài báo gốc (url_launcher)
}
```

### ArticleListItem — tap mở URL gốc

```dart
onTap: () async {
  final uri = Uri.parse(article.url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
},
```

---

## 8. Feature: Search Screen

### UX Flow

```
SearchBar (autofocus khi vào màn hình)
│
├── [empty state] → "Gợi ý: GPT-6, Bitcoin, Riot Games..."
├── [typing < 2 chars] → hint text
├── [loading] → shimmer
└── [results] → danh sách EventSummary cards rút gọn
```

### Debounce implementation

Provider tự debounce 400ms (xem mục 5). UI chỉ cần:

```dart
TextField(
  onChanged: (v) => ref.read(searchQueryProvider.notifier).update(v),
  decoration: const InputDecoration(
    hintText: 'Tìm sự kiện, từ khóa...',
    prefixIcon: Icon(Icons.search),
  ),
)
```

---

## 9. Caching Strategy (Hive)

### Cache layers

| Layer    | Scope                    | TTL    |
| -------- | ------------------------ | ------ |
| Memory   | Riverpod provider cache  | app session |
| Disk     | Hive boxes               | 30 min |
| HTTP     | Dio cache interceptor    | 2 min  |

### Hive boxes

```dart
// Mở khi app khởi động
await Hive.openBox<String>('events_feed');    // JSON string
await Hive.openBox<String>('event_details');  // keyed by event_id
await Hive.openBox<String>('categories');
```

### Cache-first + stale-while-revalidate

```dart
Future<List<EventSummary>> getFeed({...}) async {
  final cacheKey = 'feed_${category}_$period';
  final cached = _cacheBox.get(cacheKey);

  if (cached != null) {
    final data = _parseCache(cached);
    // revalidate in background
    unawaited(_fetchAndUpdateCache(cacheKey, params));
    return data;
  }

  return _fetchAndUpdateCache(cacheKey, params);
}
```

---

## 10. Theme System

### app_colors.dart

```dart
class AppColors {
  // Light
  static const background     = Color(0xFFF8F9FA);
  static const surface        = Color(0xFFFFFFFF);
  static const primary        = Color(0xFF1A1A2E);
  static const accent         = Color(0xFF4361EE);
  static const textPrimary    = Color(0xFF1A1A2E);
  static const textSecondary  = Color(0xFF6C757D);
  static const divider        = Color(0xFFE9ECEF);

  // Dark
  static const darkBackground    = Color(0xFF0D0D1A);
  static const darkSurface       = Color(0xFF1A1A2E);
  static const darkTextPrimary   = Color(0xFFF8F9FA);
  static const darkTextSecondary = Color(0xFFADB5BD);
}
```

### Category badge colors

```dart
const categoryColors = {
  'technology': Color(0xFF4361EE),
  'economy':    Color(0xFF2EC4B6),
  'gaming':     Color(0xFFE63946),
  'sports':     Color(0xFF06D6A0),
  'science':    Color(0xFF8338EC),
  'world':      Color(0xFFFF9F1C),
};
```

---

## 11. Error Handling

### AsyncValue pattern trong UI

```dart
// Trong build():
final feedAsync = ref.watch(feedProvider(...));

return feedAsync.when(
  data: (result) => EventList(events: result.data),
  loading: () => const EventListShimmer(),
  error: (err, _) => ErrorView(
    error: err,
    onRetry: () => ref.invalidate(feedProvider),
  ),
);
```

### ErrorView — hiển thị theo loại lỗi

```dart
class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  String get _message => switch (error) {
    NetworkException() => 'Không có kết nối internet',
    NotFoundException() => 'Không tìm thấy nội dung',
    ServerException()  => 'Lỗi server, vui lòng thử lại',
    _                  => 'Đã có lỗi xảy ra',
  };
}
```

---

## 12. Performance Considerations

### Image loading

```dart
CachedNetworkImage(
  imageUrl: event.thumbnailUrl ?? '',
  placeholder: (_, __) => const ThumbnailSkeleton(),
  errorWidget: (_, __, ___) => const ThumbnailFallback(),
  memCacheWidth: 400,   // giảm memory footprint
  maxWidthDiskCache: 800,
)
```

### List performance

- Dùng `const` constructor cho widgets không thay đổi
- `RepaintBoundary` bọc EventCard để isolate repaint
- `AutomaticKeepAliveClientMixin` cho tab content (home tabs) để giữ scroll position

### Avoid rebuild

- Dùng `select()` để chỉ rebuild khi field cần thiết thay đổi:

```dart
final count = ref.watch(feedFilterProvider.select((f) => f.period));
```

---

## 13. App Config

### app_config.dart

```dart
class AppConfig {
  final String baseUrl;
  final Duration connectTimeout;
  final Duration receiveTimeout;

  const AppConfig._({
    required this.baseUrl,
    required this.connectTimeout,
    required this.receiveTimeout,
  });

  factory AppConfig.development() => const AppConfig._(
    baseUrl: 'http://10.0.2.2:8000/api/v1',  // Android emulator → localhost
    connectTimeout: Duration(seconds: 10),
    receiveTimeout: Duration(seconds: 15),
  );

  factory AppConfig.production() => const AppConfig._(
    baseUrl: 'https://api.rwnews.app/api/v1',
    connectTimeout: Duration(seconds: 10),
    receiveTimeout: Duration(seconds: 15),
  );
}
```

---

## 14. Riverpod Provider Registration

### main.dart

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(AppConfig.production()),
      ],
      child: const RWNewsApp(),
    ),
  );
}
```

### app.dart

```dart
class RWNewsApp extends ConsumerWidget {
  const RWNewsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'RWnews',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
```

---

## 15. Testing Strategy

| Layer      | Tool                  | What to test                    |
| ---------- | --------------------- | ------------------------------- |
| Unit       | flutter_test          | Providers logic, date formatters |
| Widget     | flutter_test          | EventCard, TimelineView rendering |
| Integration| integration_test      | Home → Detail navigation flow   |
| Golden     | golden_toolkit        | EventCard light/dark themes     |

### Mocking network trong tests

```dart
final container = ProviderContainer(
  overrides: [
    eventRepositoryProvider.overrideWithValue(FakeEventRepository()),
  ],
);
```

---

## 16. pubspec.yaml (core dependencies)

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.0
  riverpod_annotation: ^2.3.0
  go_router: ^13.0.0
  dio: ^5.4.0
  hive_flutter: ^1.1.0
  freezed_annotation: ^2.4.0
  json_annotation: ^4.9.0
  cached_network_image: ^3.3.0
  google_fonts: ^6.2.0
  intl: ^0.19.0
  url_launcher: ^6.2.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  build_runner: ^2.4.0
  freezed: ^2.5.0
  json_serializable: ^6.8.0
  riverpod_generator: ^2.4.0
  flutter_lints: ^4.0.0
```
