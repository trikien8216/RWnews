import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/data/event_repository.dart';
import '../../../shared/models/event.dart';

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider =
    FutureProvider.autoDispose<List<EventSummary>>((ref) async {
  final query = ref.watch(searchQueryProvider);
  final trimmed = query.trim();

  if (trimmed.length < 2) return [];

  await Future<void>.delayed(const Duration(milliseconds: 400));

  if (trimmed != ref.read(searchQueryProvider).trim()) {
    return [];
  }

  ref.keepAlive();

  final repo = ref.watch(eventRepositoryProvider);
  return repo.search(trimmed);
});
