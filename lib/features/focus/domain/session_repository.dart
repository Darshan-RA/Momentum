import 'focus_session.dart';
import 'reflection.dart';

abstract class SessionRepository {
  /// Insert or update by id. Saving the same finished session twice is harmless.
  Future<void> save(FocusSession session);
  Future<FocusSession?> byId(String id);
  Future<FocusSession?> activeSession();

  /// Completed and ended-early sessions, oldest first.
  Future<List<FocusSession>> finishedSessions();
  Future<void> saveReflection(Reflection reflection);
  Future<Reflection?> reflectionFor(String sessionId);
}
