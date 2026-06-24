class TimelineArticle {
  final String id;
  final String title;
  final String source;
  final String url;

  const TimelineArticle({
    required this.id,
    required this.title,
    required this.source,
    required this.url,
  });

  factory TimelineArticle.fromJson(Map<String, dynamic> json) {
    return TimelineArticle(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      source: json['source'] as String? ?? '',
      url: json['url'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'source': source,
        'url': url,
      };
}

class TimelineEntry {
  final String id;
  final String label;
  final DateTime occurredAt;
  final TimelineArticle? article;

  const TimelineEntry({
    required this.id,
    required this.label,
    required this.occurredAt,
    this.article,
  });

  factory TimelineEntry.fromJson(Map<String, dynamic> json) {
    final articleJson = json['article'];
    return TimelineEntry(
      id: json['id'].toString(),
      label: json['label'] as String? ?? '',
      occurredAt:
          DateTime.tryParse(json['occurred_at']?.toString() ?? '') ??
              DateTime.now(),
      article: articleJson is Map<String, dynamic>
          ? TimelineArticle.fromJson(articleJson)
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'occurred_at': occurredAt.toIso8601String(),
        'article': article?.toJson(),
      };
}

class TimelineResponse {
  final String eventId;
  final List<TimelineEntry> entries;

  const TimelineResponse({required this.eventId, required this.entries});

  factory TimelineResponse.fromJson(Map<String, dynamic> json) {
    return TimelineResponse(
      eventId: json['event_id'].toString(),
      entries: (json['entries'] as List<dynamic>?)
              ?.map((e) => TimelineEntry.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
