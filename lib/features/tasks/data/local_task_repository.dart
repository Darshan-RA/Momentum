import 'package:sqflite/sqflite.dart';

import '../domain/subject.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';

class LocalTaskRepository implements TaskRepository {
  LocalTaskRepository(this._db);

  final Database _db;

  @override
  Future<List<Subject>> subjects() async {
    final rows = await _db.query('subjects', orderBy: 'rowid ASC');
    return rows.map(_subjectFrom).toList();
  }

  @override
  Future<void> saveSubject(Subject s) => _upsert('subjects', s.id, {
    'id': s.id,
    'title': s.title,
    'color_key': s.colorKey,
    'archived_at': _ms(s.archivedAt),
  });

  @override
  Future<List<Task>> tasks() async {
    final rows = await _db.query('tasks', orderBy: 'created_at ASC, rowid ASC');
    return rows.map(_taskFrom).toList();
  }

  @override
  Future<void> saveTask(Task t) => _upsert('tasks', t.id, {
    'id': t.id,
    'subject_id': t.subjectId,
    'title': t.title,
    'due_at': _ms(t.dueAt),
    'status': t.status.name,
    'estimated_sessions': t.estimatedSessions,
    'completed_at': _ms(t.completedAt),
    'created_at': _ms(t.createdAt),
  });

  // Update-then-insert (not REPLACE): REPLACE deletes the row first, which
  // would trigger ON DELETE SET NULL on tasks when saving a subject.
  Future<void> _upsert(
    String table,
    String id,
    Map<String, Object?> values,
  ) async {
    final changed = await _db.update(
      table,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) {
      await _db.insert(table, values);
    }
  }

  static int? _ms(DateTime? d) => d?.toUtc().millisecondsSinceEpoch;

  static DateTime? _dt(Object? ms) => ms == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(ms as int, isUtc: true).toLocal();

  static Subject _subjectFrom(Map<String, Object?> r) => Subject(
    id: r['id']! as String,
    title: r['title']! as String,
    colorKey: r['color_key']! as String,
    archivedAt: _dt(r['archived_at']),
  );

  static Task _taskFrom(Map<String, Object?> r) => Task(
    id: r['id']! as String,
    subjectId: r['subject_id'] as String?,
    title: r['title']! as String,
    dueAt: _dt(r['due_at']),
    status: TaskStatus.values.firstWhere(
      (s) => s.name == r['status'],
      orElse: () => TaskStatus.todo,
    ),
    estimatedSessions: r['estimated_sessions'] as int?,
    completedAt: _dt(r['completed_at']),
    createdAt: _dt(r['created_at'])!,
  );
}
