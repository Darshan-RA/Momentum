/// Optional "session finished" notification. The default does nothing, so the
/// timer is fully reliable without any permission. See optional adapter notes
/// in docs/release_checklist.md for a flutter_local_notifications version.
abstract class NotificationService {
  Future<void> scheduleCompletion({required DateTime at});
  Future<void> cancel();
}

class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  Future<void> scheduleCompletion({required DateTime at}) async {}

  @override
  Future<void> cancel() async {}
}
