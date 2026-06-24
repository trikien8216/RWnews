import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../home/ui/widgets/event_card.dart';
import '../../../shared/widgets/loading_shimmer.dart';
import '../providers/search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with AutomaticKeepAliveClientMixin {
  late final TextEditingController _controller;
  final _listKey = const PageStorageKey<String>('search_results_list');

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final query = ref.watch(searchQueryProvider);
    final resultsAsync = ref.watch(searchResultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          label: 'Tìm kiếm sự kiện',
          child: TextField(
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'Tìm sự kiện, từ khóa...',
              border: InputBorder.none,
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (v) =>
                ref.read(searchQueryProvider.notifier).state = v,
          ),
        ),
      ),
      body: _buildBody(query, resultsAsync),
    );
  }

  Widget _buildBody(String query, AsyncValue resultsAsync) {
    if (query.trim().isEmpty) {
      return const _EmptySuggestions();
    }

    if (query.trim().length < 2) {
      return const Center(
        child: Text('Nhập ít nhất 2 ký tự để tìm kiếm'),
      );
    }

    return resultsAsync.when(
      data: (events) {
        if (events.isEmpty) {
          return const Center(child: Text('Không tìm thấy kết quả'));
        }
        return ListView.separated(
          key: _listKey,
          padding: const EdgeInsets.all(16),
          itemCount: events.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => EventCard(event: events[i]),
        );
      },
      loading: () => const LoadingShimmer(),
      error: (err, _) => Center(
        child: Text('Lỗi tìm kiếm: $err'),
      ),
    );
  }
}

class _EmptySuggestions extends StatelessWidget {
  const _EmptySuggestions();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search, size: 48, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              'Gợi ý: GPT-6, Bitcoin, Riot Games...',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
