import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../home/data/event_repository.dart';
import '../../../shared/models/event.dart';
import '../../../shared/models/timeline_entry.dart';

final eventDetailProvider = FutureProvider.autoDispose
    .family<EventDetail, String>((ref, id) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getEventDetail(id);
});

final timelineProvider = FutureProvider.autoDispose
    .family<TimelineResponse, String>((ref, eventId) async {
  final repo = ref.watch(eventRepositoryProvider);
  return repo.getTimeline(eventId);
});
