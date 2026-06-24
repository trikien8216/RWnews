import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/models/event.dart';
import '../data/event_repository.dart';
import 'feed_filter_provider.dart';

class FeedListState {
  const FeedListState({
    this.events = const [],
    this.page = 1,
    this.hasMore = true,
    this.isLoadingMore = false,
  });

  final List<EventSummary> events;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  FeedListState copyWith({
    List<EventSummary>? events,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
  }) {
    return FeedListState(
      events: events ?? this.events,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
    );
  }
}

final feedProvider =
    StateNotifierProvider.autoDispose<FeedNotifier, AsyncValue<FeedListState>>(
  (ref) {
    final filter = ref.watch(feedFilterProvider);
    return FeedNotifier(ref, filter);
  },
);

class FeedNotifier extends StateNotifier<AsyncValue<FeedListState>> {
  FeedNotifier(this._ref, this._filter) : super(const AsyncValue.loading()) {
    _loadInitial();
  }

  final Ref _ref;
  FeedFilter _filter;

  Future<void> _loadInitial({bool forceRefresh = false}) async {
    state = const AsyncValue.loading();
    try {
      final repo = _ref.read(eventRepositoryProvider);
      final result = await repo.getFeed(
        category: _filter.categorySlug,
        period: _filter.period,
        page: 1,
        forceRefresh: forceRefresh,
      );
      state = AsyncValue.data(
        FeedListState(
          events: result.data,
          page: 1,
          hasMore: result.hasMore,
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refresh() => _loadInitial(forceRefresh: true);

  Future<void> loadMore() async {
    final current = state.valueOrNull;
    if (current == null || !current.hasMore || current.isLoadingMore) return;

    state = AsyncValue.data(current.copyWith(isLoadingMore: true));

    try {
      final repo = _ref.read(eventRepositoryProvider);
      final nextPage = current.page + 1;
      final result = await repo.getFeed(
        category: _filter.categorySlug,
        period: _filter.period,
        page: nextPage,
      );

      state = AsyncValue.data(
        FeedListState(
          events: [...current.events, ...result.data],
          page: nextPage,
          hasMore: result.hasMore,
        ),
      );
    } catch (e) {
      state = AsyncValue.data(current.copyWith(isLoadingMore: false));
    }
  }

  void updateFilter(FeedFilter filter) {
    _filter = filter;
    _loadInitial();
  }
}
