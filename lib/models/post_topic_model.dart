class PostTopicModel {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final int postCount;
  final bool isOfficial;
  final DateTime createdAt;

  PostTopicModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.postCount = 0,
    this.isOfficial = false,
    required this.createdAt,
  });

  factory PostTopicModel.fromJson(Map<String, dynamic> json) {
    return PostTopicModel(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      slug: json['slug'] as String,
      description: json['description'] as String?,
      postCount: (json['post_count'] as num?)?.toInt() ?? 0,
      isOfficial: json['is_official'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String).toLocal(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'slug': slug,
      if (description != null) 'description': description,
    };
  }

  Map<String, dynamic> toStorageJson() {
    return {
      'id': id,
      'name': name,
      'slug': slug,
      'description': description,
      'post_count': postCount,
      'is_official': isOfficial,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  PostTopicModel copyWith({
    int? id,
    String? name,
    String? slug,
    String? description,
    int? postCount,
    bool? isOfficial,
    DateTime? createdAt,
  }) {
    return PostTopicModel(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      description: description ?? this.description,
      postCount: postCount ?? this.postCount,
      isOfficial: isOfficial ?? this.isOfficial,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
