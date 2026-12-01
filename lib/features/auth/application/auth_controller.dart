import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/auth_gateway.dart';

class AuthController extends ChangeNotifier {
  AuthController({required AuthGateway gateway}) : _gateway = gateway;

  final AuthGateway _gateway;
  StreamSubscription<CloudUser?>? _sub;

  bool busy = false;
  String? error;

  bool get configured => _gateway.isConfigured;
  CloudUser? get user => _gateway.currentUser;

  Future<void> init() async {
    await _sub?.cancel();
    _sub = _gateway.userChanges().listen((_) => notifyListeners());
  }

  static String? validate(String email, String password) {
    final e = email.trim();
    if (!e.contains('@') || e.length < 5) {
      return 'Enter a valid email address';
    }
    if (password.length < 8) {
      return 'Use at least 8 characters for the password';
    }
    return null;
  }

  Future<bool> signIn(String email, String password) =>
      _run(email, password, () => _gateway.signIn(email.trim(), password));

  Future<bool> register(String email, String password) =>
      _run(email, password, () => _gateway.register(email.trim(), password));

  Future<bool> _run(
    String email,
    String password,
    Future<CloudUser> Function() action,
  ) async {
    error = validate(email, password);
    if (error != null) {
      notifyListeners();
      return false;
    }
    busy = true;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (e) {
      error = e.message;
      return false;
    } catch (_) {
      error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _gateway.signOut();
    notifyListeners();
  }

  /// Removes cloud data first, then the account. Local data stays on the device.
  Future<bool> deleteAccount({
    required Future<void> Function(String uid) purgeCloudData,
  }) async {
    final uid = user?.uid;
    if (uid == null) {
      return false;
    }
    busy = true;
    error = null;
    notifyListeners();
    try {
      await purgeCloudData(uid);
      await _gateway.deleteAccount();
      return true;
    } catch (e) {
      error = e is AuthException
          ? e.message
          : 'Could not delete the account. Nothing was changed if this keeps failing; try signing in again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
