import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/user_model.dart';
import 'auth_services.dart';
import 'storage_service.dart';
import 'api_client.dart';

class AppState extends ChangeNotifier {
  final StorageService storage;
  final AuthService auth;
  final ApiClient api;

  UserModel? _user;
  ThemeMode _themeMode = ThemeMode.system;
  String _workspace = 'personal';
  bool _ready = false;
  bool _biometricEnabled = false;
  Map<String, dynamic>? activeQueueTicket;

  AppState({
    required this.storage,
    required this.auth,
    required this.api,
  });

  UserModel? get user => _user;
  bool get isAuthenticated => _user != null;
  ThemeMode get themeMode => _themeMode;
  String get workspace => _workspace;
  bool get ready => _ready;
  bool get biometricEnabled => _biometricEnabled;
  bool get isOrgMode => _workspace.startsWith('org:');
  bool get isWorkerMode => _workspace == 'worker';
  bool get isPersonalMode => _workspace == 'personal';

  String? get activeOrgId {
    if (!_workspace.startsWith('org:')) return null;
    return _workspace.substring(4);
  }

  Future<void> bootstrap() async {
    await storage.init();
    _themeMode = _parseTheme(storage.themeMode);
    _workspace = storage.activeWorkspace;
    _biometricEnabled = storage.biometricEnabled;
    _user = storage.cachedUser;

    User? fbUser;
    try {
      if (Firebase.apps.isNotEmpty) {
        fbUser = FirebaseAuth.instance.currentUser;
      }
    } catch (_) {
      fbUser = null;
    }

    if (fbUser != null) {
      try {
        _user = await auth.syncWithBackend();
      } catch (_) {}
    } else {
      _user = null;
      await storage.clearSession();
    }

    _ready = true;
    notifyListeners();
  }

  ThemeMode _parseTheme(String v) {
    switch (v) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final key = mode == ThemeMode.light
        ? 'light'
        : mode == ThemeMode.dark
            ? 'dark'
            : 'system';
    await storage.setThemeMode(key);
    notifyListeners();
  }

  Future<void> setWorkspace(String ws) async {
    _workspace = ws;
    await storage.setActiveWorkspace(ws);
    notifyListeners();
  }

  Future<void> setUser(UserModel? u) async {
    _user = u;
    await storage.setCachedUser(u);
    notifyListeners();
  }

  Future<void> setBiometric(bool enabled) async {
    _biometricEnabled = enabled;
    await storage.setBiometricEnabled(enabled);
    notifyListeners();
  }

  void setActiveQueueTicket(Map<String, dynamic>? ticket) {
    activeQueueTicket = ticket;
    notifyListeners();
  }

  Future<void> refreshProfile() async {
    try {
      _user = await auth.fetchMe();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> signOut() async {
    await auth.signOut();
    _user = null;
    activeQueueTicket = null;
    _workspace = 'personal';
    await storage.setActiveWorkspace('personal');
    notifyListeners();
  }
}
