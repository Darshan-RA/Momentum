import 'package:flutter/foundation.dart';

import '../../data/local/profile_store.dart';
import '../onboarding/domain/profile.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this._store);

  final ProfileStore _store;
  Profile _profile = const Profile();

  Profile get profile => _profile;

  Future<void> load() async {
    _profile = await _store.load();
    notifyListeners();
  }

  /// Returns false if the profile could not be saved (state is left unchanged).
  Future<bool> update(Profile next) async {
    try {
      await _store.save(next);
      _profile = next;
      notifyListeners();
      return true;
    } catch (e) {
      debugPrint('Profile save failed: $e');
      return false;
    }
  }
}
