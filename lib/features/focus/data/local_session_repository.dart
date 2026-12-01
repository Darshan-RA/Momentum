import 'package:sqflite/sqflite.dart';

import '../../../data/local/db_time.dart';
import '../domain/focus_session.dart';
import '../domain/reflection.dart';
import '../domain/session_repository.dart';

class LocalSessionRepository implements SessionRepository {
  LocalSessionRepository(this._db);

  final Database _db;

  @override
  Future<void> save(FocusSession s) async {
    final values = <String, Object?>{
      'id': s.id,
      'task_id': s.taskId,
      'planned_seconds': s.plannedSeconds,
      'actual_seconds': s.actualSeconds,
      'started_at': msOf(s.startedAt),
      'ended_at': msOf(s.endedAt),
      'state': s.state.name,
      'intention': s.intention,
      'plan': s.plan,
      'protection_mode': s.protectionMode,
      'pause_count': s.pauseCount,
      'running_since': msOf(s.runningSince),
      'last_seen_at': msOf(s.lastSeenAt),
    };
    // One atomic write per call; update-then-insert keeps the row (no REPLACE).
    await _db.transaction((txn) async {
      final changed = await txn.update(
        'sessions',
        values,
        where: 'id = ?',
        whereArgs: [s.id],
      );
      if (changed == 0) {
        await txn.insert('sessions', values);
      }
    });
  }

  @override
  Future<FocusSession?> byId(String id) async {
    final rows = await _db.query('sessions', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : _from(rows.first);
  }

  @override
  Future<FocusSession?> activeSession() async {
    final rows = await _db.query(
      'sessions',
      where: "state IN ('running', 'paused')",
      orderBy: 'started_at DESC',
      limit: 1,
    );
    return rows.isEmpty ? null : _from(rows.first);
  }

  @override
  Future<List<FocusSession>> finishedSessions() async {
    final rows = await _db.query(
      'sessions',
      where: "state IN ('completed', 'endedEarly')",
      orderBy: 'ended_at ASC, rowid ASC',
    );
    return rows.map(_from).toList();
  }

  @override
  Future<void> saveReflection(Reflection r) async {
    await _db.insert('reflections', {
      'session_id': r.sessionId,
      'feedback': r.feedback,
      'note': r.note,
      'created_at': msOf(r.createdAt),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Reflection?> reflectionFor(String sessionId) async {
    final rows = await _db.query(
      'reflections',
      where: 'session_id = ?',
      whereArgs: [sessionId],
    );
    if (rows.isEmpty) {
      return null;
    }
    final r = rows.first;
    return Reflection(
      sessionId: sessionId,
      feedback: r['feedback'] as String?,
      note: r['note'] as String?,
      createdAt: utcOf(r['created_at'])!,
    );
  }

  static FocusSession _from(Map<String, Object?> r) => FocusSession(
    id: r['id']! as String,
    taskId: r['task_id'] as String?,
    plannedSeconds: r['planned_seconds']! as int,
    actualSeconds: r['actual_seconds']! as int,
    startedAt: utcOf(r['started_at'])!,
    endedAt: utcOf(r['ended_at']),
    state: SessionState.values.firstWhere(
      (s) => s.name == r['state'],
      orElse: () => SessionState.endedEarly,
    ),
    intention: r['intention'] as String?,
    plan: r['plan'] as String?,
    protectionMode: r['protection_mode']! as String,
    pauseCount: r['pause_count']! as int,
    runningSince: utcOf(r['running_since']),
    lastSeenAt: utcOf(r['last_seen_at']),
  );
}
