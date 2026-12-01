import 'dart:math' as math;

import '../../core/time/clock.dart';
import '../../features/focus/domain/session_repository.dart';
import '../remote/cloud_session_store.dart';
import 'sync_outbox.dart';
import 'synced_session.dart';

/// Local-first sync: sessions are always saved on the device first; this only
/// uploads them afterwards, with deterministic ids and retry with backoff.
class SyncService {
  SyncService({
    required SyncOutbox outbox,
    required CloudSessionStore cloud,
    required SessionRepository sessions,
    required Clock clock,
    required String? Function() userId,
    required bool Function() enabled,
  }) : _outbox = outbox,
       _cloud = cloud,
       _sessions = sessions,
       _clock = clock,
       _userId = userId,
       _enabled = enabled;

  final SyncOutbox _outbox;
  final CloudSessionStore _cloud;
  final SessionRepository _sessions;
  final Clock _clock;
  final String? Function() _userId;
  final bool Function() _enabled;

  bool _flushing = false;

  /// Sync needs BOTH an account and the user's explicit consent.
  bool get active => _enabled() && _userId() != null;

  Future<int> pendingCount() => _outbox.pendingCount();

  Future<void> enqueue(String sessionId) =>
      _outbox.enqueue(sessionId, _clock.now().toUtc());

  /// Guest-to-account migration: queue every existing finished session.
  /// Safe to repeat: ids are unique in the queue and in the cloud.
  Future<void> enqueueAllFinished() async {
    for (final s in await _sessions.finishedSessions()) {
      await enqueue(s.id);
    }
  }

  /// Uploads due items. Returns how many were uploaded.
  Future<int> flush() async {
    final uid = _userId();
    if (!active || uid == null || _flushing) {
      return 0;
    }
    _flushing = true;
    var sent = 0;
    try {
      final now = _clock.now().toUtc();
      for (final item in await _outbox.due(now)) {
        final s = await _sessions.byId(item.sessionId);
        if (s == null || s.isActive) {
          await _outbox.markDone(item.sessionId);
          continue;
        }
        try {
          await _cloud.upsertSession(uid, SyncedSession.from(s));
          await _outbox.markDone(item.sessionId);
          sent++;
        } catch (_) {
          final attempts = item.attempts + 1;
          await _outbox.markFailed(
            item.sessionId,
            attempts,
            now.add(_backoff(attempts)),
          );
        }
      }
    } finally {
      _flushing = false;
    }
    return sent;
  }

  static Duration _backoff(int attempts) =>
      Duration(minutes: math.min(60, 1 << math.min(attempts, 6)));

  Future<List<Map<String, Object?>>> exportCloud(String uid) =>
      _cloud.exportAll(uid);

  Future<void> deleteCloudData(String uid) async {
    await _cloud.deleteAllUserData(uid);
    await _outbox.clear();
  }
}
