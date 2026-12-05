import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_model.dart';
import 'api_client.dart';
import 'storage_service.dart';

/// Real auth only — no demo users.
class AuthService {
  final FirebaseAuth? _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  final ApiClient api;
  final StorageService storage;

  AuthService({
    required this.api,
    required this.storage,
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  }) : _firebaseAuth = firebaseAuth ?? _safeFirebaseAuth(),
       _googleSignIn =
           googleSignIn ?? GoogleSignIn(scopes: ['email', 'profile']);

  static FirebaseAuth? _safeFirebaseAuth() {
    try {
      if (Firebase.apps.isEmpty) return null;
      return FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  bool get isFirebaseReady => _firebaseAuth != null;

  Stream<User?> get authStateChanges =>
      _firebaseAuth?.authStateChanges() ?? const Stream.empty();

  User? get firebaseUser => _firebaseAuth?.currentUser;

  void _requireFirebase() {
    if (_firebaseAuth == null) {
      throw Exception(
        'Firebase is not initialized. Check firebase_options.dart and main.dart.',
      );
    }
  }

  Future<UserModel> syncWithBackend() async {
    _requireFirebase();
    final fbUser = _firebaseAuth!.currentUser;
    if (fbUser == null) throw Exception('Not signed in');
    final idToken = await fbUser.getIdToken(true);
    if (idToken == null || idToken.isEmpty) {
      throw Exception('Could not get Firebase ID token');
    }

    final res = await api.dio.post(
      '/auth/firebase/',
      data: {'id_token': idToken},
      options: Options(headers: {'Authorization': 'Bearer $idToken'}),
    );

    final raw = res.data;
    final userJson = raw is Map && raw['user'] != null
        ? Map<String, dynamic>.from(raw['user'] as Map)
        : Map<String, dynamic>.from(raw as Map);

    final user = UserModel.fromJson(userJson);
    await storage.setCachedUser(user);
    return user;
  }

  Future<UserModel> signInWithEmail(String email, String password) async {
    _requireFirebase();
    await _firebaseAuth!.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return syncWithBackend();
  }

  Future<UserModel> registerWithEmail({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    _requireFirebase();
    final cred = await _firebaseAuth!.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(fullName.trim());
    return syncWithBackend();
  }

  Future<void> sendPasswordResetEmail(String email) async {
    _requireFirebase();
    await _firebaseAuth!.sendPasswordResetEmail(email: email.trim());
  }

  Future<UserModel> signInWithGoogle() async {
    _requireFirebase();
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) throw Exception('Google sign-in cancelled');
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await _firebaseAuth!.signInWithCredential(credential);
    return syncWithBackend();
  }

  Future<UserModel> fetchMe() async {
    final res = await api.dio.get('/auth/me/');
    final user = UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
    await storage.setCachedUser(user);
    return user;
  }

  Future<UserModel> updateProfile({
    String? fullName,
    String? phone,
    MultipartFile? avatar,
  }) async {
    final form = FormData();
    if (fullName != null) form.fields.add(MapEntry('full_name', fullName));
    if (phone != null) form.fields.add(MapEntry('phone', phone));
    if (avatar != null) form.files.add(MapEntry('avatar', avatar));

    final res = await api.dio.patch('/auth/me/', data: form);
    final user = UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
    await storage.setCachedUser(user);
    return user;
  }

  Future<void> deleteAccount() async {
    await api.dio.delete('/auth/me/delete-account/');
    await signOut();
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    try {
      await _firebaseAuth?.signOut();
    } catch (_) {}
    await storage.clearSession();
  }
}
