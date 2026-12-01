class OutboxItem {
  const OutboxItem({
    required this.sessionId,
    required this.attempts,
    required this.nextAttemptAt,
  });

  final String sessionId;
  final int attempts;
  final DateTime nextAttemptAt;
}

/// Durable queue of session ids waiting to be uploaded (one row per id).
abstract class SyncOutbox {
  Future<void> enqueue(String sessionId, DateTime now);
  Future<List<OutboxItem>> due(DateTime now);
  Future<void> markDone(String sessionId);
  Future<void> markFailed(
    String sessionId,
    int attempts,
    DateTime nextAttemptAt,
  );
  Future<int> pendingCount();
  Future<void> clear();
}
