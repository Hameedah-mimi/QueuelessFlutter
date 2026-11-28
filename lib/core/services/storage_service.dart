import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class StorageService {
  static const _kOnboarding = 'hasSeenOnboarding';
  static const _kTheme = 'themeMode';
  static const _kWorkspace = 'activeWorkspace';
  static const _kUser = 'cachedUser';
  static const _kBiometric = 'biometricLock';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    if (_prefs == null) {
      throw StateError('StorageService not initialized. Call init() first.');
    }
    return _prefs!;
  }

  // Onboarding
  bool get hasSeenOnboarding => prefs.getBool(_kOnboarding) ?? false;
  Future<void> setHasSeenOnboarding(bool v) => prefs.setBool(_kOnboarding, v);

  // Theme: system | light | dark
  String get themeMode => prefs.getString(_kTheme) ?? 'system';
  Future<void> setThemeMode(String mode) => prefs.setString(_kTheme, mode);

  // Workspace: personal | org:<id> | worker
  String get activeWorkspace => prefs.getString(_kWorkspace) ?? 'personal';
  Future<void> setActiveWorkspace(String v) => prefs.setString(_kWorkspace, v);

  // Cached user
  UserModel? get cachedUser {
    final raw = prefs.getString(_kUser);
    if (raw == null) return null;
    try {
      return UserModel.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> setCachedUser(UserModel? user) async {
    if (user == null) {
      await prefs.remove(_kUser);
    } else {
      await prefs.setString(_kUser, jsonEncode(user.toJson()));
    }
  }

  // Biometric
  bool get biometricEnabled => prefs.getBool(_kBiometric) ?? false;
  Future<void> setBiometricEnabled(bool v) => prefs.setBool(_kBiometric, v);

  Future<void> clearSession() async {
    await prefs.remove(_kUser);
    // keep onboarding + theme
  }
}
