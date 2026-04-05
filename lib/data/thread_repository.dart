import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../models/category.dart';
import '../models/post.dart';
import '../models/reply.dart';
import 'app_database.dart';

class ThreadRepository {
  ThreadRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  final Uuid _uuid = const Uuid();

  Future<List<Post>> getPosts({String? categoryId}) async {
    final db = await _database.database;
    final rows = categoryId != null
        ? await db.query(
            'posts',
            where: 'category_id = ? AND deleted_at IS NULL',
            whereArgs: [categoryId],
            orderBy: 'created_at DESC',
          )
        : await db.query(
            'posts',
            where: 'deleted_at IS NULL',
            orderBy: 'created_at DESC',
          );
    return rows.map(Post.fromMap).toList();
  }

  Future<List<Category>> getCategories() async {
    final db = await _database.database;
    final rows = await db.query('categories', orderBy: 'created_at ASC');
    return rows.map(Category.fromMap).toList();
  }

  Future<Category> createCategory({required String name}) async {
    final db = await _database.database;
    final category = Category(
      id: _uuid.v7(),
      name: name,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return category;
  }

  Future<Post> createPost({
    required String content,
    required String authorId,
    String? categoryId,
  }) async {
    final db = await _database.database;
    final post = Post(
      id: _uuid.v7(),
      content: content,
      authorId: authorId,
      categoryId: categoryId,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    await db.insert('posts', post.toMap());
    return post;
  }

  Future<List<Reply>> getRepliesByPostId(String postId) async {
    final db = await _database.database;
    final rows = await db.query(
      'replies',
      where: 'post_id = ?',
      whereArgs: [postId],
      orderBy: 'created_at ASC',
    );
    return rows.map(Reply.fromMap).toList();
  }

  Future<Reply> createReply({
    required String postId,
    required String content,
    required String authorId,
    String? parentReplyId,
  }) async {
    final db = await _database.database;
    final reply = Reply(
      id: _uuid.v7(),
      postId: postId,
      parentReplyId: parentReplyId,
      content: content,
      authorId: authorId,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );

    await db.insert('replies', reply.toMap());
    return reply;
  }

  Future<void> deletePost(String id) async {
    final db = await _database.database;
    await db.update(
      'posts',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteReply(String id) async {
    final db = await _database.database;
    await db.update(
      'replies',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> isLiked(String targetId, String userId) async {
    final db = await _database.database;
    final rows = await db.query(
      'likes',
      where: 'target_id = ? AND user_id = ?',
      whereArgs: [targetId, userId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> getLikeCount(String targetId) async {
    final db = await _database.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) FROM likes WHERE target_id = ?',
      [targetId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// 좋아요 토글. 반환값 = 토글 후 isLiked 상태
  Future<bool> toggleLike({
    required String targetId,
    required String targetType,
    required String userId,
  }) async {
    final db = await _database.database;
    final existing = await db.query(
      'likes',
      where: 'target_id = ? AND user_id = ?',
      whereArgs: [targetId, userId],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert('likes', {
        'id': _uuid.v7(),
        'target_id': targetId,
        'target_type': targetType,
        'user_id': userId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    } else {
      await db.delete(
        'likes',
        where: 'target_id = ? AND user_id = ?',
        whereArgs: [targetId, userId],
      );
      return false;
    }
  }

  Future<void> seedIfEmpty() async {
    final db = await _database.database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM posts'),
    );

    if ((count ?? 0) > 0) return;

    await _seedSampleData(db);
  }

  Future<void> _seedSampleData(Database db) async {
    final now = DateTime.now();

    final post1 = Post(
      id: _uuid.v7(),
      content: '제주도 여행 계획',
      authorId: 'me',
      createdAt: now.subtract(const Duration(hours: 3)).millisecondsSinceEpoch,
    );
    final post2 = Post(
      id: _uuid.v7(),
      content: '오늘 해야 할 일',
      authorId: 'me',
      createdAt: now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
    );
    final post3 = Post(
      id: _uuid.v7(),
      content: '고양이 병원',
      authorId: 'me',
      createdAt: now.subtract(const Duration(hours: 1)).millisecondsSinceEpoch,
    );

    await db.insert('posts', post1.toMap());
    await db.insert('posts', post2.toMap());
    await db.insert('posts', post3.toMap());

    final r1 = Reply(
      id: _uuid.v7(),
      postId: post1.id,
      parentReplyId: null,
      content: '언제갈까?',
      authorId: 'hyunsoo',
      createdAt: now
          .subtract(const Duration(minutes: 30))
          .millisecondsSinceEpoch,
    );
    final r2 = Reply(
      id: _uuid.v7(),
      postId: post1.id,
      parentReplyId: r1.id,
      content: '5월?',
      authorId: 'wife',
      createdAt: now
          .subtract(const Duration(minutes: 20))
          .millisecondsSinceEpoch,
    );
    final r3 = Reply(
      id: _uuid.v7(),
      postId: post1.id,
      parentReplyId: r2.id,
      content: '좋다',
      authorId: 'hyunsoo',
      createdAt: now
          .subtract(const Duration(minutes: 10))
          .millisecondsSinceEpoch,
    );

    await db.insert('replies', r1.toMap());
    await db.insert('replies', r2.toMap());
    await db.insert('replies', r3.toMap());
  }
}
