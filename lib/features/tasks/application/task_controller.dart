import 'package:flutter/foundation.dart';

import '../domain/subject.dart';
import '../domain/task.dart';
import '../domain/task_repository.dart';

enum LoadStatus { loading, ready, failed }

class TaskController extends ChangeNotifier {
  TaskController(this._repo);

  final TaskRepository _repo;

  LoadStatus status = LoadStatus.loading;
  String? filterSubjectId;

  List<Subject> _subjects = const [];
  List<Task> _tasks = const [];

  static String? validateTitle(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) {
      return 'Enter a short title';
    }
    if (t.length > 120) {
      return 'Keep it under 120 characters';
    }
    return null;
  }

  static String? validateSubjectTitle(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) {
      return 'Enter a subject name';
    }
    if (t.length > 40) {
      return 'Keep it under 40 characters';
    }
    return null;
  }

  List<Subject> get subjects =>
      List.unmodifiable(_subjects.where((s) => s.archivedAt == null));

  Subject? subjectById(String? id) {
    if (id == null) {
      return null;
    }
    for (final s in _subjects) {
      if (s.id == id) {
        return s;
      }
    }
    return null;
  }

  Task? taskById(String? id) {
    if (id == null) {
      return null;
    }
    for (final t in _tasks) {
      if (t.id == id) {
        return t;
      }
    }
    return null;
  }

  int completedBetween(DateTime start, DateTime end) => _tasks.where((task) {
    final completed = task.completedAt;
    return completed != null &&
        !completed.isBefore(start) &&
        completed.isBefore(end);
  }).length;

  /// Open (not done, not archived) tasks, due-soonest first.
  List<Task> get openTasks {
    final list = _tasks.where((t) => t.isOpen).toList()..sort(_compare);
    return list;
  }

  /// Tasks shown on the Tasks screen: not archived, filtered by subject.
  List<Task> get visibleTasks {
    final list = _tasks
        .where(
          (t) =>
              t.status != TaskStatus.archived &&
              (filterSubjectId == null || t.subjectId == filterSubjectId),
        )
        .toList();
    list.sort((a, b) {
      if (a.isOpen != b.isOpen) {
        return a.isOpen ? -1 : 1;
      }
      return _compare(a, b);
    });
    return list;
  }

  static int _compare(Task a, Task b) {
    final ad = a.dueAt;
    final bd = b.dueAt;
    if (ad != null && bd != null) {
      final c = ad.compareTo(bd);
      if (c != 0) {
        return c;
      }
    } else if (ad != null) {
      return -1;
    } else if (bd != null) {
      return 1;
    }
    return a.createdAt.compareTo(b.createdAt);
  }

  Future<void> load() async {
    status = LoadStatus.loading;
    notifyListeners();
    try {
      _subjects = await _repo.subjects();
      _tasks = await _repo.tasks();
      status = LoadStatus.ready;
    } catch (e) {
      debugPrint('Task load failed: $e');
      status = LoadStatus.failed;
    }
    notifyListeners();
  }

  void setFilter(String? subjectId) {
    filterSubjectId = subjectId;
    notifyListeners();
  }

  /// Returns the existing subject when the name already exists (case-insensitive),
  /// so retrying onboarding never creates duplicates. Null on invalid input or failure.
  Future<Subject?> createSubject(String rawTitle) async {
    if (validateSubjectTitle(rawTitle) != null) {
      return null;
    }
    final title = rawTitle.trim();
    for (final s in _subjects) {
      if (s.archivedAt == null &&
          s.title.toLowerCase() == title.toLowerCase()) {
        return s;
      }
    }
    final colorKey =
        Subject.colorKeys[_subjects.length % Subject.colorKeys.length];
    final subject = Subject.create(title: title, colorKey: colorKey);
    final ok = await _write(() => _repo.saveSubject(subject));
    return ok ? subject : null;
  }

  Future<bool> saveTask(Task task) => _write(() => _repo.saveTask(task));

  Future<bool> setDone(Task task, bool done) => saveTask(
    task.copyWith(
      status: done ? TaskStatus.done : TaskStatus.todo,
      completedAt: done ? task.completedAt ?? DateTime.now() : null,
      clearCompletion: !done,
    ),
  );

  Future<bool> archiveTask(Task task) =>
      saveTask(task.copyWith(status: TaskStatus.archived));

  Future<bool> _write(Future<void> Function() action) async {
    try {
      await action();
      _subjects = await _repo.subjects();
      _tasks = await _repo.tasks();
      status = LoadStatus.ready;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Task write failed: $e');
      return false;
    }
  }
}
