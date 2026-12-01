import 'package:sqflite/sqflite.dart';

import '../local/db_time.dart';
import 'sync_outbox.dart';

class LocalSyncOutbox implements SyncOutbox {
  LocalSyncOutbox(this._db);

  final Database _db;

  @override
  Future<void> enqueue(String sessionId, DateTime now) async {
    await _db.insert(
      'sync_outbox',
      {'session_id': sessionId, 'attempts': 0, 'next_attempt_at': msOf(now)},
      conflictAlgorithm: ConflictAlgorithm.ignore, // already queued: keep it
    );
  }

  @override
  Future<List<OutboxItem>> due(DateTime now) async {
    final rows = await _db.query(
      'sync_outbox',
      where: 'next_attempt_at <= ?',
      whereArgs: [msOf(now)],
      orderBy: 'next_attempt_at ASC',
    );
    return rows
        .map(
          (r) => OutboxItem(
            sessionId: r['session_id']! as String,
            attempts: r['attempts']! as int,
            nextAttemptAt: utcOf(r['next_attempt_at'])!,
          ),
        )
        .toList();
  }

  @override
  Future<void> markDone(String sessionId) => _db.delete(
    'sync_outbox',
    where: 'session_id = ?',
    whereArgs: [sessionId],
  );

  @override
  Future<void> markFailed(
    String sessionId,
    int attempts,
    DateTime nextAttemptAt,
  ) => _db.update(
    'sync_outbox',
    {'attempts': attempts, 'next_attempt_at': msOf(nextAttemptAt)},
    where: 'session_id = ?',
    whereArgs: [sessionId],
  );

  @override
  Future<int> pendingCount() async =>
      Sqflite.firstIntValue(
        await _db.rawQuery('SELECT COUNT(*) FROM sync_outbox'),
      ) ??
      0;

  @override
  Future<void> clear() => _db.delete('sync_outbox');
}
