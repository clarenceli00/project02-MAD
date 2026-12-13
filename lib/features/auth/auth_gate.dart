import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../app/app_shell.dart';
import 'auth_repository.dart';
import 'sign_in_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthRepository();

    return StreamBuilder<User?>(
      stream: auth.authStateChanges(),
      builder: (context, snapshot) {
        // Wait for Firebase to check the saved session.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Show an error if checking authentication fails.
        if (snapshot.hasError) {
          return const Scaffold(
            body: Center(
              child: Text('Authentication error. Please restart the app.'),
            ),
          );
        }

        // If the user is signed in, show the home screen.
        if (snapshot.hasData) {
          return AppShell(
            onSignOut: () async {
              await auth.signOut();
            },
          );
        }

        // Otherwise, show the Sign In screen.
        return const SignInScreen();
      },
    );
  }
}
