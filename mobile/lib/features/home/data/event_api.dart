import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/event.dart';
import '../../../shared/models/timeline_entry.dart';

class EventApi {
  EventApi(this._dio);

  final Dio _dio;

  Future<PaginatedResult<EventSummary>> getFeed({
    String? category,
    String period = 'today',
    int page = 1,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/events',
      queryParameters: {
        if (category != null) 'category': category,
        'period': period,
        'page': page,
      },
    );

    final data = response.data!;
    final items = (data['data'] as List<dynamic>)
        .map((e) => EventSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    final pagination = Pagination.fromJson(
      data['pagination'] as Map<String, dynamic>,
    );

    return PaginatedResult(data: items, pagination: pagination);
  }

  Future<EventDetail> getEventDetail(String id) async {
    final response = await _dio.get<Map<String, dynamic>>('/events/$id');
    return EventDetail.fromJson(response.data!);
  }

  Future<TimelineResponse> getTimeline(String eventId) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/events/$eventId/timeline');
    return TimelineResponse.fromJson(response.data!);
  }

  Future<List<EventSummary>> search(String query, {int page = 1}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/search',
      queryParameters: {'q': query, 'page': page},
    );

    final data = response.data!;
    return (data['data'] as List<dynamic>)
        .map((e) => EventSummary.fromSearchJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Category>> getCategories() async {
    final response = await _dio.get<List<dynamic>>('/categories');
    return response.data!
        .map((e) => Category.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

final eventApiProvider = Provider<EventApi>((ref) {
  return EventApi(ref.watch(dioProvider));
});
