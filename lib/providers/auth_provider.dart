import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  bool _isLoading = false;
  String? _error;

  AuthProvider() {
    _authService.authStateChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
    _user = _authService.currentUser;
  }

  User? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isLoading => _isLoading;
  String? get displayName => _user?.displayName;
  String? get email => _user?.email;
  String? get photoUrl => _user?.photoURL;
  String? get error => _error;

  Future<bool> signInWithGoogle() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await _authService.signInWithGoogle();
      _isLoading = false;
      notifyListeners();
      return user != null;
    } catch (e) {
      _isLoading = false;
      _error = "Sign-in failed. Check your connection and try again.";
      debugPrint('Google Sign-In Error: $e');
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithEmail(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final user = await _authService.signInWithEmail(email, password);
      return user != null;
    } on FirebaseAuthException catch (e) {
      debugPrint('Email Sign-In Error: ${e.code}');
      _error = switch (e.code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'invalid-email' =>
          'Email or password is incorrect.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'network-request-failed' =>
          'Sign-in failed. Check your connection and try again.',
        _ => 'Sign-in failed. Please try again.',
      };
      return false;
    } catch (e) {
      debugPrint('Email Sign-In Error: $e');
      _error = 'Sign-in failed. Please try again.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<void> signOut() async {
    await _authService.signOut();
  }

  /// Permanently deletes the account and all cloud data. Returns null on
  /// success, or a user-facing message on failure/cancellation.
  Future<String?> deleteAccount() async {
    _isLoading = true;
    notifyListeners();
    try {
      if (!await _authService.reauthenticate()) {
        return 'Account deletion cancelled.';
      }
      await FirestoreService().deleteAllUserData();
      await _authService.deleteAccount();
      return null;
    } on FirebaseAuthException catch (e) {
      debugPrint('Account deletion error: ${e.code}');
      if (e.code == 'requires-recent-login') {
        return 'Please sign out, sign in again, then retry.';
      }
      return "Couldn't delete your account. Please try again.";
    } catch (e) {
      debugPrint('Account deletion error: $e');
      return "Couldn't delete your account. Please try again.";
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
