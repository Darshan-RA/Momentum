import '../sync/synced_session.dart';

/// Remote storage for synced sessions. The document id is the session id, so
/// retrying an upload overwrites the same record and never duplicates it.
abstract class CloudSessionStore {
  Future<void> upsertSession(String uid, SyncedSession session);
  Future<List<Map<String, Object?>>> exportAll(String uid);
  Future<void> deleteAllUserData(String uid);
}

class UnavailableCloudStore implements CloudSessionStore {
  const UnavailableCloudStore();

  Never _fail() => throw StateError('Cloud storage is not configured');

  @override
  Future<void> upsertSession(String uid, SyncedSession session) async =>
      _fail();

  @override
  Future<List<Map<String, Object?>>> exportAll(String uid) async => _fail();

  @override
  Future<void> deleteAllUserData(String uid) async => _fail();
}
