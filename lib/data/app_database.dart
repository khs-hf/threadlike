import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'threadlike.db');

    _database = await openDatabase(
      path,
      version: 4,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT UNIQUE NOT NULL,
            created_at INTEGER
          );
        ''');

        await db.execute('''
          CREATE TABLE posts (
            id TEXT PRIMARY KEY,
            content TEXT,
            author_id TEXT,
            category_id TEXT,
            created_at INTEGER,
            deleted_at INTEGER
          );
        ''');

        await db.execute('''
          CREATE TABLE replies (
            id TEXT PRIMARY KEY,
            post_id TEXT,
            parent_reply_id TEXT,
            content TEXT,
            author_id TEXT,
            created_at INTEGER,
            deleted_at INTEGER
          );
        ''');

        await db.execute(
          'CREATE INDEX idx_replies_post_id_created_at ON replies(post_id, created_at);',
        );
        await db.execute(
          'CREATE INDEX idx_replies_parent_reply_id ON replies(parent_reply_id);',
        );

        await db.execute('''
          CREATE TABLE likes (
            id TEXT PRIMARY KEY,
            target_id TEXT NOT NULL,
            target_type TEXT NOT NULL,
            user_id TEXT NOT NULL,
            created_at INTEGER,
            UNIQUE(target_id, user_id)
          );
        ''');
        await db.execute(
          'CREATE INDEX idx_likes_target_id ON likes(target_id);',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS categories (
              id TEXT PRIMARY KEY,
              name TEXT UNIQUE NOT NULL,
              created_at INTEGER
            );
          ''');
          await db.execute('ALTER TABLE posts ADD COLUMN category_id TEXT;');
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE posts ADD COLUMN deleted_at INTEGER;');
          await db.execute(
            'ALTER TABLE replies ADD COLUMN deleted_at INTEGER;',
          );
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS likes (
              id TEXT PRIMARY KEY,
              target_id TEXT NOT NULL,
              target_type TEXT NOT NULL,
              user_id TEXT NOT NULL,
              created_at INTEGER,
              UNIQUE(target_id, user_id)
            );
          ''');
          await db.execute(
            'CREATE INDEX IF NOT EXISTS idx_likes_target_id ON likes(target_id);',
          );
        }
      },
    );

    return _database!;
  }
}
