import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId:
        '1083792167536-no8rrq2m0ju2mmnr1qn8me5lq5hh35qk.apps.googleusercontent.com',
  );

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<User?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      rethrow;
    }
  }

  /// Signs in an existing email/password account. There is no sign-up in the
  /// app: these accounts (e.g. the Play reviewer's) are created in the
  /// Firebase console, so reviewers avoid Google's new-device checks.
  Future<User?> signInWithEmail(String email, String password) async {
    final userCredential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return userCredential.user;
  }

  /// Whether the signed-in user uses an email/password account rather than
  /// Google.
  bool get usesPassword =>
      _auth.currentUser?.providerData
          .any((p) => p.providerId == EmailAuthProvider.PROVIDER_ID) ??
      false;

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  /// Re-verifies the user with Google. Firebase requires a recent sign-in
  /// before sensitive operations such as deleting the account. Returns false
  /// if the user cancelled.
  Future<bool> reauthenticate() async {
    final user = _auth.currentUser;
    if (user == null) return false;
    // Password accounts have no in-app re-sign-in prompt: only go ahead if
    // the sign-in is fresh enough for Firebase, before any data is deleted.
    if (usesPassword) {
      final last = user.metadata.lastSignInTime;
      if (last == null ||
          DateTime.now().difference(last) > const Duration(minutes: 4)) {
        throw FirebaseAuthException(code: 'requires-recent-login');
      }
      return true;
    }
    final googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return false;
    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );
    await user.reauthenticateWithCredential(credential);
    return true;
  }

  /// Deletes the Firebase account and revokes the app's Google access.
  Future<void> deleteAccount() async {
    await _auth.currentUser?.delete();
    try {
      await _googleSignIn.disconnect();
    } catch (_) {
      // Already disconnected; nothing to revoke.
    }
    await _auth.signOut();
  }
}
