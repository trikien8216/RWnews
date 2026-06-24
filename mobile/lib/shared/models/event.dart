import 'article.dart';
import 'category.dart';

class Pagination {
  final int page;
  final int pageSize;
  final int total;

  const Pagination({
    required this.page,
    required this.pageSize,
    required this.total,
  });

  bool get hasMore => page * pageSize < total;

  factory Pagination.fromJson(Map<String, dynamic> json) {
    return Pagination(
      page: json['page'] as int? ?? 1,
      pageSize: json['page_size'] as int? ?? 20,
      total: json['total'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'page': page,
        'page_size': pageSize,
        'total': total,
      };
}

class PaginatedResult<T> {
  final List<T> data;
  final Pagination pagination;

  const PaginatedResult({required this.data, required this.pagination});

  bool get hasMore => pagination.hasMore;
}

class EventSummary {
  final String id;
  final String title;
  final String? summary;
  final Category category;
  final double importanceScore;
  final int articleCount;
  final List<String> sources;
  final String? thumbnailUrl;
  final DateTime firstSeenAt;
  final DateTime lastUpdatedAt;

  const EventSummary({
    required this.id,
    required this.title,
    this.summary,
    required this.category,
    required this.importanceScore,
    required this.articleCount,
    required this.sources,
    this.thumbnailUrl,
    required this.firstSeenAt,
    required this.lastUpdatedAt,
  });

  factory EventSummary.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];
    return EventSummary(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String?,
      category: categoryJson is Map<String, dynamic>
          ? Category.fromJson(categoryJson)
          : Category.unknown(),
      importanceScore: (json['importance_score'] as num?)?.toDouble() ?? 0,
      articleCount: json['article_count'] as int? ?? 0,
      sources: (json['sources'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      thumbnailUrl: json['thumbnail_url'] as String?,
      firstSeenAt: parseDateTime(json['first_seen_at']) ?? DateTime.now(),
      lastUpdatedAt: parseDateTime(json['last_updated_at']) ?? DateTime.now(),
    );
  }

  factory EventSummary.fromSearchJson(Map<String, dynamic> json) {
    return EventSummary(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      category: Category.unknown(),
      importanceScore: 0,
      articleCount: json['article_count'] as int? ?? 0,
      sources: const [],
      firstSeenAt: DateTime.now(),
      lastUpdatedAt: parseDateTime(json['last_updated_at']) ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'summary': summary,
        'category': category.toJson(),
        'importance_score': importanceScore,
        'article_count': articleCount,
        'sources': sources,
        'thumbnail_url': thumbnailUrl,
        'first_seen_at': firstSeenAt.toIso8601String(),
        'last_updated_at': lastUpdatedAt.toIso8601String(),
      };

  static DateTime? parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}

class SourceBreakdown {
  final String name;
  final int articleCount;

  const SourceBreakdown({required this.name, required this.articleCount});

  factory SourceBreakdown.fromJson(Map<String, dynamic> json) {
    return SourceBreakdown(
      name: json['name'] as String? ?? '',
      articleCount: json['article_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'article_count': articleCount,
      };
}

class RelatedEvent {
  final String id;
  final String title;
  final int articleCount;

  const RelatedEvent({
    required this.id,
    required this.title,
    required this.articleCount,
  });

  factory RelatedEvent.fromJson(Map<String, dynamic> json) {
    return RelatedEvent(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      articleCount: json['article_count'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'article_count': articleCount,
      };
}

class EventDetail {
  final String id;
  final String title;
  final String? summary;
  final Category category;
  final double importanceScore;
  final int articleCount;
  final DateTime firstSeenAt;
  final DateTime lastUpdatedAt;
  final List<Article> articles;
  final List<SourceBreakdown> sources;
  final List<RelatedEvent> relatedEvents;

  const EventDetail({
    required this.id,
    required this.title,
    this.summary,
    required this.category,
    required this.importanceScore,
    required this.articleCount,
    required this.firstSeenAt,
    required this.lastUpdatedAt,
    required this.articles,
    required this.sources,
    required this.relatedEvents,
  });

  factory EventDetail.fromJson(Map<String, dynamic> json) {
    final categoryJson = json['category'];
    return EventDetail(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String?,
      category: categoryJson is Map<String, dynamic>
          ? Category.fromJson(categoryJson)
          : Category.unknown(),
      importanceScore: (json['importance_score'] as num?)?.toDouble() ?? 0,
      articleCount: json['article_count'] as int? ?? 0,
      firstSeenAt:
          EventSummary.parseDateTime(json['first_seen_at']) ?? DateTime.now(),
      lastUpdatedAt: EventSummary.parseDateTime(json['last_updated_at']) ??
          DateTime.now(),
      articles: (json['articles'] as List<dynamic>?)
              ?.map((e) => Article.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      sources: (json['sources'] as List<dynamic>?)
              ?.map((e) => SourceBreakdown.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      relatedEvents: (json['related_events'] as List<dynamic>?)
              ?.map((e) => RelatedEvent.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'summary': summary,
        'category': category.toJson(),
        'importance_score': importanceScore,
        'article_count': articleCount,
        'first_seen_at': firstSeenAt.toIso8601String(),
        'last_updated_at': lastUpdatedAt.toIso8601String(),
        'articles': articles.map((e) => e.toJson()).toList(),
        'sources': sources.map((e) => e.toJson()).toList(),
        'related_events': relatedEvents.map((e) => e.toJson()).toList(),
      };
}
