class Post {
  const Post({
    required this.id,
    required this.content,
    required this.authorId,
    required this.createdAt,
    this.categoryId,
    this.deletedAt,
  });

  final String id;
  final String content;
  final String authorId;
  final int createdAt;
  final String? categoryId;
  final int? deletedAt;

  bool get isDeleted => deletedAt != null;

  factory Post.fromMap(Map<String, Object?> map) {
    return Post(
      id: map['id'] as String,
      content: map['content'] as String,
      authorId: map['author_id'] as String,
      createdAt: map['created_at'] as int,
      categoryId: map['category_id'] as String?,
      deletedAt: map['deleted_at'] as int?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'content': content,
      'author_id': authorId,
      'created_at': createdAt,
      'category_id': categoryId,
      'deleted_at': deletedAt,
    };
  }
}
