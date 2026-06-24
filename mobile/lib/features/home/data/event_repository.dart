import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';

import '../../../core/providers/core_providers.dart';
import '../../../shared/models/category.dart';
import '../../../shared/models/event.dart';
import '../../../shared/models/timeline_entry.dart';
import 'event_api.dart';

const _cacheTtl = Duration(minutes: 30);

class EventRepository {
  EventRepository({
    required EventApi api,
    required Box<String> feedBox,
    required Box<String> detailBox,
    required Box<String> categoriesBox,
  })  : _api = api,
        _feedBox = feedBox,
        _detailBox = detailBox,
        _categoriesBox = categoriesBox;

  final EventApi _api;
  final Box<String> _feedBox;
  final Box<String> _detailBox;
  final Box<String> _categoriesBox;

  String _feedKey(String? category, String period, int page) =>
      'feed_${category ?? 'all'}_${period}_p$page';

  bool _isStale(String? cached) {
    if (cached == null) return true;
    try {
      final map = jsonDecode(cached) as Map<String, dynamic>;
      final cachedAt = DateTime.parse(map['cached_at'] as String);
      return DateTime.now().difference(cachedAt) > _cacheTtl;
    } catch (_) {
      return true;
    }
  }

  Map<String, dynamic>? _readCache(String? cached) {
    if (cached == null) return null;
    try {
      return jsonDecode(cached) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  PaginatedResult<EventSummary>? _parseFeedCache(Map<String, dynamic> map) {
    final payload = map['payload'] as Map<String, dynamic>?;
    if (payload == null) return null;

    final items = (payload['data'] as List<dynamic>)
        .map((e) => EventSummary.fromJson(e as Map<String, dynamic>))
        .toList();
    final pagination = Pagination.fromJson(
      payload['pagination'] as Map<String, dynamic>,
    );
    return PaginatedResult(data: items, pagination: pagination);
  }

  Future<void> _writeCache(Box<String> box, String key, Object payload) async {
    await box.put(
      key,
      jsonEncode({
        'cached_at': DateTime.now().toIso8601String(),
        'payload': payload,
      }),
    );
  }

  Future<PaginatedResult<EventSummary>> getFeed({
    String? category,
    String period = 'today',
    int page = 1,
    bool forceRefresh = false,
  }) async {
    final cacheKey = _feedKey(category, period, page);
    final cached = _feedBox.get(cacheKey);

    if (!forceRefresh && cached != null && !_isStale(cached)) {
      final parsed = _parseFeedCache(_readCache(cached)!);
      if (parsed != null) {
        unawaited(_fetchAndCacheFeed(category, period, page, cacheKey));
        return parsed;
      }
    }

    return _fetchAndCacheFeed(category, period, page, cacheKey);
  }

  Future<PaginatedResult<EventSummary>> _fetchAndCacheFeed(
    String? category,
    String period,
    int page,
    String cacheKey,
  ) async {
    final result = await _api.getFeed(
      category: category,
      period: period,
      page: page,
    );

    await _writeCache(_feedBox, cacheKey, {
      'data': result.data.map((e) => e.toJson()).toList(),
      'pagination': result.pagination.toJson(),
    });

    return result;
  }

  Future<EventDetail> getEventDetail(
    String id, {
    bool forceRefresh = false,
  }) async {
    final cacheKey = 'detail_$id';
    final cached = _detailBox.get(cacheKey);

    if (!forceRefresh && cached != null && !_isStale(cached)) {
      final map = _readCache(cached);
      if (map != null) {
        unawaited(_fetchAndCacheDetail(id, cacheKey));
        return EventDetail.fromJson(map['payload'] as Map<String, dynamic>);
      }
    }

    return _fetchAndCacheDetail(id, cacheKey);
  }

  Future<EventDetail> _fetchAndCacheDetail(String id, String cacheKey) async {
    final detail = await _api.getEventDetail(id);
    await _writeCache(_detailBox, cacheKey, detail.toJson());
    return detail;
  }

  Future<TimelineResponse> getTimeline(String eventId) async {
    return _api.getTimeline(eventId);
  }

  Future<List<EventSummary>> search(String query) async {
    return _api.search(query);
  }

  Future<List<Category>> getCategories({bool forceRefresh = false}) async {
    const cacheKey = 'all';
    final cached = _categoriesBox.get(cacheKey);

    if (!forceRefresh && cached != null && !_isStale(cached)) {
      final map = _readCache(cached);
      if (map != null) {
        unawaited(_fetchAndCacheCategories(cacheKey));
        return (map['payload'] as List<dynamic>)
            .map((e) => Category.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    }

    return _fetchAndCacheCategories(cacheKey);
  }

  Future<List<Category>> _fetchAndCacheCategories(String cacheKey) async {
    final categories = await _api.getCategories();
    await _writeCache(
      _categoriesBox,
      cacheKey,
      categories.map((e) => e.toJson()).toList(),
    );
    return categories;
  }
}

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  return EventRepository(
    api: ref.watch(eventApiProvider),
    feedBox: ref.watch(eventsFeedBoxProvider),
    detailBox: ref.watch(eventDetailsBoxProvider),
    categoriesBox: ref.watch(categoriesBoxProvider),
  );
});
