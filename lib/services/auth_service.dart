import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'app_settings_store.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _syncProfile(credential.user);
    return credential;
  }

  Future<UserCredential> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    final cleanName = name.trim();
    if (user != null && cleanName.isNotEmpty) {
      await user.updateDisplayName(cleanName);
      await user.reload();
    }
    await _syncProfile(_auth.currentUser ?? user);
    return credential;
  }

  Future<UserCredential> signInWithGoogle() async {
    await GoogleSignIn.instance.initialize();
    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-google-id-token',
        message: 'Google did not return an ID token.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final userCredential = await _auth.signInWithCredential(credential);
    await _syncProfile(userCredential.user);
    return userCredential;
  }

  Future<void> sendPasswordResetEmail(String email) {
    return _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> signOut() async {
    await GoogleSignIn.instance.signOut();
    await _auth.signOut();
    await AppSettingsStore.instance.resetLocalUser();
  }

  Future<void> syncCurrentUserProfile() => _syncProfile(_auth.currentUser);

  Future<void> _syncProfile(User? user) async {
    if (user == null) return;
    await AppSettingsStore.instance.updateAuthenticatedUser(
      id: user.uid,
      email: user.email ?? 'user@signbridge.local',
      name: user.displayName,
    );
  }
}
