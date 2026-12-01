import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// SQLite schema with versioned migrations.
/// To change the schema: append a function to [_migrations] and nothing else.
class AppDatabase {
  AppDatabase._();

  static final List<Future<void> Function(Database)> _migrations = [
    _v1,
    _v2,
    _v3,
    _v4,
  ];

  static Future<Database> open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, 'momentum.db'),
      version: _migrations.length,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) => _migrate(db, 0, version),
      onUpgrade: _migrate,
    );
  }

  static Future<void> _migrate(Database db, int from, int to) async {
    for (var v = from; v < to; v++) {
      await _migrations[v](db);
    }
  }

  static Future<void> _v1(Database db) async {
    await db.execute('''
      CREATE TABLE subjects (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        color_key TEXT NOT NULL,
        archived_at INTEGER
      )''');
    await db.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        subject_id TEXT REFERENCES subjects(id) ON DELETE SET NULL,
        title TEXT NOT NULL,
        due_at INTEGER,
        status TEXT NOT NULL,
        estimated_sessions INTEGER,
        created_at INTEGER NOT NULL
      )''');
    await db.execute('CREATE INDEX idx_tasks_subject ON tasks(subject_id)');
  }

  /// Part 06: focus sessions and reflections.
  static Future<void> _v2(Database db) async {
    await db.execute('''
      CREATE TABLE sessions (
        id TEXT PRIMARY KEY,
        task_id TEXT REFERENCES tasks(id) ON DELETE SET NULL,
        planned_seconds INTEGER NOT NULL,
        actual_seconds INTEGER NOT NULL,
        started_at INTEGER NOT NULL,
        ended_at INTEGER,
        state TEXT NOT NULL,
        intention TEXT,
        plan TEXT,
        protection_mode TEXT NOT NULL,
        pause_count INTEGER NOT NULL,
        running_since INTEGER,
        last_seen_at INTEGER
      )''');
    await db.execute('CREATE INDEX idx_sessions_state ON sessions(state)');
    await db.execute('CREATE INDEX idx_sessions_ended ON sessions(ended_at)');
    await db.execute('''
      CREATE TABLE reflections (
        session_id TEXT PRIMARY KEY REFERENCES sessions(id) ON DELETE CASCADE,
        feedback TEXT,
        note TEXT,
        created_at INTEGER NOT NULL
      )''');
  }

  /// Part 13: durable outbox for optional cloud sync (one row per session id).
  static Future<void> _v3(Database db) async {
    await db.execute('''
      CREATE TABLE sync_outbox (
        session_id TEXT PRIMARY KEY,
        attempts INTEGER NOT NULL,
        next_attempt_at INTEGER NOT NULL
      )''');
  }

  static Future<void> _v4(Database db) =>
      db.execute('ALTER TABLE tasks ADD COLUMN completed_at INTEGER');
}
