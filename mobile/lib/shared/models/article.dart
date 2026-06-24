class Article {
  final String id;
  final String title;
  final String? summary;
  final String sourceName;
  final String url;
  final String? thumbnailUrl;
  final DateTime publishedAt;

  const Article({
    required this.id,
    required this.title,
    this.summary,
    required this.sourceName,
    required this.url,
    this.thumbnailUrl,
    required this.publishedAt,
  });

  factory Article.fromJson(Map<String, dynamic> json) {
    final source = json['source'];
    String sourceName = '';
    if (source is Map) {
      sourceName = source['name']?.toString() ?? source['slug']?.toString() ?? '';
    } else if (source is String) {
      sourceName = source;
    }

    return Article(
      id: json['id'].toString(),
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String?,
      sourceName: sourceName,
      url: json['url'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String?,
      publishedAt: DateTime.tryParse(json['published_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'summary': summary,
        'source': {'name': sourceName},
        'url': url,
        'thumbnail_url': thumbnailUrl,
        'published_at': publishedAt.toIso8601String(),
      };
}
