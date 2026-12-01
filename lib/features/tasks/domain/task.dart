import '../../../core/ids.dart';

enum TaskStatus { todo, done, archived }

class Task {
  const Task({
    required this.id,
    required this.title,
    required this.createdAt,
    this.subjectId,
    this.dueAt,
    this.status = TaskStatus.todo,
    this.estimatedSessions,
    this.completedAt,
  });

  factory Task.create({
    required String title,
    required DateTime now,
    String? subjectId,
    DateTime? dueAt,
    int? estimatedSessions,
  }) => Task(
    id: newId(),
    title: title.trim(),
    createdAt: now,
    subjectId: subjectId,
    dueAt: dueAt,
    estimatedSessions: estimatedSessions,
  );

  final String id;
  final String title;
  final DateTime createdAt;
  final String? subjectId;
  final DateTime? dueAt;
  final TaskStatus status;
  final int? estimatedSessions;
  final DateTime? completedAt;

  bool get isOpen => status == TaskStatus.todo;

  Task copyWith({
    String? title,
    String? subjectId,
    bool clearSubject = false,
    DateTime? dueAt,
    bool clearDue = false,
    TaskStatus? status,
    int? estimatedSessions,
    bool clearEstimate = false,
    DateTime? completedAt,
    bool clearCompletion = false,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      createdAt: createdAt,
      subjectId: clearSubject ? null : (subjectId ?? this.subjectId),
      dueAt: clearDue ? null : (dueAt ?? this.dueAt),
      status: status ?? this.status,
      estimatedSessions: clearEstimate
          ? null
          : (estimatedSessions ?? this.estimatedSessions),
      completedAt: clearCompletion ? null : (completedAt ?? this.completedAt),
    );
  }
}
