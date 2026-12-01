import 'subject.dart';
import 'task.dart';

/// Save methods insert or update by id. Tasks are archived, never deleted,
/// so future session history keeps valid task references.
abstract class TaskRepository {
  Future<List<Subject>> subjects();
  Future<void> saveSubject(Subject subject);
  Future<List<Task>> tasks();
  Future<void> saveTask(Task task);
}
