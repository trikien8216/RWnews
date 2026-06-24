import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/widgets/error_view.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../providers/feed_filter_provider.dart';
import '../providers/feed_provider.dart';
import 'widgets/category_filter_bar.dart';
import 'widgets/event_card.dart';
import 'widgets/period_tab_bar.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  final _scrollController = ScrollController();
  final _listKey = const PageStorageKey<String>('home_feed_list');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final max = _scrollController.position.maxScrollExtent;
    if (max <= 0) return;
    final current = _scrollController.position.pixels;
    if (current >= max * 0.8) {
      ref.read(feedProvider.notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.listen(feedFilterProvider, (prev, next) {
      if (prev?.categorySlug != next.categorySlug ||
          prev?.period != next.period) {
        ref.invalidate(feedProvider);
      }
    });

    final feedAsync = ref.watch(feedProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('RWnews'),
        actions: [
          Semantics(
            label: 'Tìm kiếm',
            button: true,
            child: IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => context.goNamed('search'),
            ),
          ),
          Semantics(
            label: 'Cài đặt',
            button: true,
            child: IconButton(
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.goNamed('settings'),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CategoryFilterBar(),
          const PeriodTabBar(),
          Expanded(
            child: feedAsync.when(
              data: (state) {
                if (state.events.isEmpty) {
                  return const Center(child: Text('Không có sự kiện nào'));
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(feedProvider.notifier).refresh(),
                  child: ListView.separated(
                    key: _listKey,
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    cacheExtent: 600,
                    addAutomaticKeepAlives: false,
                    addRepaintBoundaries: true,
                    itemCount: state.events.length + (state.isLoadingMore ? 1 : 0),
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      if (index >= state.events.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                        );
                      }
                      return EventCard(event: state.events[index]);
                    },
                  ),
                );
              },
              loading: () => const LoadingShimmer(),
              error: (err, _) => ErrorView(
                error: err,
                onRetry: () => ref.invalidate(feedProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
