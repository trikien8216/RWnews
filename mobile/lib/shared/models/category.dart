class Category {
  final int? id;
  final String slug;
  final String name;
  final String? icon;

  const Category({
    this.id,
    required this.slug,
    required this.name,
    this.icon,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['id'] as int?,
      slug: json['slug'] as String? ?? 'unknown',
      name: json['name'] as String? ?? 'Khác',
      icon: json['icon'] as String?,
    );
  }

  factory Category.unknown() {
    return const Category(slug: 'unknown', name: 'Khác');
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'name': name,
        'icon': icon,
      };

  Category copyWith({
    int? id,
    String? slug,
    String? name,
    String? icon,
  }) {
    return Category(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      icon: icon ?? this.icon,
    );
  }
}
