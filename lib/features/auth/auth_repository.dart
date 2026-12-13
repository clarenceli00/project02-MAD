import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class AuthRepository {
  // Connect to Firebase Authentication.
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get the currently signed-in user.
  User? get currentUser => _auth.currentUser;

  // Listen for login and logout changes.
  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  // Register a new user.
  Future<void> register(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Sign in with an existing account.
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Send a password reset email.
  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Sign out.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // Sign in with a Google account on Chrome.
  Future<void> signInWithGoogle() async {
    // For now, Google sign-in is only configured for web.
    if (!kIsWeb) {
      throw UnsupportedError(
        'Google sign-in is currently available on web only.',
      );
    }

    // Open Google's sign-in popup.
    final googleProvider = GoogleAuthProvider();

    await _auth.signInWithPopup(googleProvider);
  }
}
