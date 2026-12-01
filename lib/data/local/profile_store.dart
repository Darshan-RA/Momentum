import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/onboarding/domain/profile.dart';

abstract class ProfileStore {
  Future<Profile> load();
  Future<void> save(Profile profile);
}

class SharedPreferencesProfileStore implements ProfileStore {
  static const String _key = 'profile_v1';

  @override
  Future<Profile> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) {
      return const Profile();
    }
    try {
      return Profile.fromJson(
        Map<String, Object?>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      // Unreadable data: safely restart onboarding rather than crash.
      return const Profile();
    }
  }

  @override
  Future<void> save(Profile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(profile.toJson()));
  }
}
