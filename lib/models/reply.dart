class Reply {
  const Reply({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.content,
    required this.createdAt,
    this.parentReplyId,
    this.deletedAt,
  });

  final String id;
  final String postId;
  final String authorId;
  final String content;
  final int createdAt;
  final String? parentReplyId;
  final int? deletedAt;

  bool get isDeleted => deletedAt != null;

  factory Reply.fromMap(Map<String, Object?> map) {
    return Reply(
      id: map['id'] as String,
      postId: map['post_id'] as String,
      parentReplyId: map['parent_reply_id'] as String?,
      content: map['content'] as String,
      authorId: map['author_id'] as String,
      createdAt: map['created_at'] as int,
      deletedAt: map['deleted_at'] as int?,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'post_id': postId,
      'parent_reply_id': parentReplyId,
      'content': content,
      'author_id': authorId,
      'created_at': createdAt,
      'deleted_at': deletedAt,
    };
  }
}
