import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// Single owner of all SQL access. Nothing else in the app touches sqflite.
class DatabaseService {
  DatabaseService({DatabaseFactory? factory, String? path})
      : _factory = factory ?? databaseFactory,
        _path = path; // ignore: prefer_initializing_formals

  static const _version = 2;
  final DatabaseFactory _factory;
  final String? _path;
  Database? _db;

  Future<Database> get _database async => _db ??= await _open();

  Future<Database> _open() async {
    final path = _path ?? p.join(await _factory.getDatabasesPath(), 'feedback.db');
    return _factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: _version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onUpgrade: (db, from, to) async {
          // v2: device the issue happened on (may differ from collector).
          if (from < 2) {
            await db.execute('ALTER TABLE feedback ADD COLUMN issue_device TEXT');
          }
        },
        onCreate: (db, _) async {
          final batch = db.batch()
            ..execute('''
              CREATE TABLE device_owner (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                uid TEXT NOT NULL,
                email TEXT NOT NULL,
                display_name TEXT NOT NULL,
                photo_url TEXT,
                bound_at TEXT NOT NULL
              )''')
            ..execute('''
              CREATE TABLE feedback (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                owner_uid TEXT NOT NULL,
                owner_email TEXT NOT NULL,
                user_name TEXT NOT NULL,
                user_email TEXT NOT NULL,
                user_contact TEXT NOT NULL,
                issue_title TEXT NOT NULL,
                severity TEXT NOT NULL DEFAULT 'medium',
                description TEXT NOT NULL,
                device_info TEXT NOT NULL,
                issue_device TEXT,
                created_at TEXT NOT NULL
              )''')
            ..execute('''
              CREATE TABLE media (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                feedback_id INTEGER NOT NULL
                  REFERENCES feedback(id) ON DELETE CASCADE,
                local_path TEXT NOT NULL,
                public_uri TEXT,
                type TEXT NOT NULL
              )''')
            ..execute(
                'CREATE INDEX idx_feedback_owner ON feedback(owner_uid)')
            ..execute('CREATE INDEX idx_media_feedback ON media(feedback_id)');
          await batch.commit(noResult: true);
        },
      ),
    );
  }

  // ---- Device owner (exactly one row, id = 1) ----

  Future<DeviceOwner?> getOwner() async {
    final db = await _database;
    final rows = await db.query('device_owner', where: 'id = 1');
    return rows.isEmpty ? null : DeviceOwner.fromMap(rows.first);
  }

  Future<void> bindOwner(DeviceOwner owner) async {
    final db = await _database;
    await db.insert(
      'device_owner',
      {...owner.toMap(), 'id': 1, 'bound_at': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  // ---- Feedback ----

  /// Inserts the entry and its media atomically. Returns the saved entry.
  Future<FeedbackEntry> insertFeedback(FeedbackEntry entry) async {
    final db = await _database;
    return db.transaction((txn) async {
      final map = entry.toMap()..remove('id');
      final id = await txn.insert('feedback', map);
      final saved = <MediaAttachment>[];
      for (final m in entry.media) {
        final row = m.toMap(id)..remove('id');
        final mid = await txn.insert('media', row);
        saved.add(m.copyWith(id: mid));
      }
      return entry.copyWith(id: id, media: saved);
    });
  }

  Future<List<FeedbackEntry>> getAllFeedback({String? ownerUid}) async {
    final db = await _database;
    final rows = await db.query(
      'feedback',
      where: ownerUid == null ? null : 'owner_uid = ?',
      whereArgs: ownerUid == null ? null : [ownerUid],
      orderBy: 'created_at DESC',
    );
    if (rows.isEmpty) return const [];
    final mediaRows = await db.query('media', orderBy: 'id ASC');
    final byFeedback = <int, List<MediaAttachment>>{};
    for (final r in mediaRows) {
      byFeedback
          .putIfAbsent(r['feedback_id']! as int, () => [])
          .add(MediaAttachment.fromMap(r));
    }
    return [
      for (final r in rows)
        FeedbackEntry.fromMap(r, byFeedback[r['id']! as int] ?? const []),
    ];
  }

  Future<int> countFeedback({String? ownerUid}) async {
    final db = await _database;
    final result = await db.rawQuery(
      ownerUid == null
          ? 'SELECT COUNT(*) AS c FROM feedback'
          : 'SELECT COUNT(*) AS c FROM feedback WHERE owner_uid = ?',
      ownerUid == null ? null : [ownerUid],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
