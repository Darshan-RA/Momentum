class CloudUser {
  const CloudUser({required this.uid, this.email});

  final String uid;
  final String? email;
}

class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Optional account boundary. Guest mode never touches this.
abstract class AuthGateway {
  /// False when no backend is configured in this build.
  bool get isConfigured;
  CloudUser? get currentUser;
  Stream<CloudUser?> userChanges();
  Future<CloudUser> signIn(String email, String password);
  Future<CloudUser> register(String email, String password);
  Future<void> signOut();
  Future<void> deleteAccount();
}

class UnavailableAuthGateway implements AuthGateway {
  @override
  bool get isConfigured => false;

  @override
  CloudUser? get currentUser => null;

  @override
  Stream<CloudUser?> userChanges() => Stream<CloudUser?>.empty();

  Never _fail() => throw const AuthException(
    'Accounts are not set up in this build. Momentum works fully without one.',
  );

  @override
  Future<CloudUser> signIn(String email, String password) async => _fail();

  @override
  Future<CloudUser> register(String email, String password) async => _fail();

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async => _fail();
}
