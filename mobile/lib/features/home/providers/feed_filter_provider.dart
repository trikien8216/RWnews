import 'package:flutter_riverpod/flutter_riverpod.dart';

class FeedFilter {
  final String? categorySlug;
  final String period;

  const FeedFilter({this.categorySlug, this.period = 'today'});

  FeedFilter copyWith({Object? categorySlug = _sentinel, String? period}) {
    return FeedFilter(
      categorySlug: categorySlug == _sentinel
          ? this.categorySlug
          : categorySlug as String?,
      period: period ?? this.period,
    );
  }
}

const _sentinel = Object();

final feedFilterProvider =
    StateNotifierProvider<FeedFilterNotifier, FeedFilter>(
  (ref) => FeedFilterNotifier(),
);

class FeedFilterNotifier extends StateNotifier<FeedFilter> {
  FeedFilterNotifier() : super(const FeedFilter());

  void setCategory(String? slug) {
    state = state.copyWith(categorySlug: slug);
  }

  void setPeriod(String period) {
    state = state.copyWith(period: period);
  }

  void clearCategory() {
    state = state.copyWith(categorySlug: null);
  }
}
