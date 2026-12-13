import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../app/app_shell.dart';
import 'auth_repository.dart';
import 'password_reset_screen.dart';
import 'register_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  // Controllers for email and password.
  final _email = TextEditingController();
  final _password = TextEditingController();

  // Firebase Authentication service.
  final _auth = AuthRepository();

  // Loading and error states.
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // Sign in using Firebase Authentication.
  Future<void> _openHome() async {
    // Prevent multiple sign-in requests.
    if (_isLoading) return;

    // Check that both fields are filled in.
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() {
        _errorMessage = 'Enter your email and password.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Sign in with Firebase.
      await _auth.signIn(_email.text.trim(), _password.text);

      if (!mounted) return;

      // Open Clarence's existing home screen.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (homeContext) => AppShell(
            onSignOut: () async {
              try {
                // Sign out from Firebase.
                await _auth.signOut();

                if (!homeContext.mounted) return;

                // Return to Sign In screen.
                Navigator.of(homeContext).pushAndRemoveUntil<void>(
                  MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
                  (_) => false,
                );
              } catch (e) {
                if (!homeContext.mounted) return;

                ScaffoldMessenger.of(homeContext).showSnackBar(
                  const SnackBar(
                    content: Text('Sign out failed. Please try again.'),
                  ),
                );
              }
            },
          ),
        ),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      // Show helpful Firebase error messages.
      setState(() {
        if (e.code == 'invalid-credential' ||
            e.code == 'wrong-password' ||
            e.code == 'user-not-found') {
          _errorMessage = 'Incorrect email or password.';
        } else if (e.code == 'invalid-email') {
          _errorMessage = 'Please enter a valid email address.';
        } else if (e.code == 'user-disabled') {
          _errorMessage = 'This account has been disabled.';
        } else if (e.code == 'too-many-requests') {
          _errorMessage = 'Too many attempts. Try again later.';
        } else if (e.code == 'network-request-failed') {
          _errorMessage = 'Check your internet connection.';
        } else {
          _errorMessage = e.message ?? 'Sign in failed.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beast Mode')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Sign in',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),

                  const SizedBox(height: 24),

                  // Email address
                  TextField(
                    controller: _email,
                    decoration: const InputDecoration(
                      labelText: 'Email address',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    autocorrect: false,
                  ),

                  const SizedBox(height: 16),

                  // Password
                  TextField(
                    controller: _password,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                  ),

                  // Forgot password
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () {
                        final email = _email.text.trim();

                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => PasswordResetScreen(email: email),
                          ),
                        );
                      },
                      child: const Text('Forgot password?'),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Display sign-in errors.
                  if (_errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),

                  const SizedBox(height: 8),

                  // Sign in button
                  FilledButton(
                    onPressed: _isLoading ? null : _openHome,
                    child: Text(_isLoading ? 'Signing in...' : 'Sign in'),
                  ),

                  const SizedBox(height: 8),

                  // Google sign-in (will implement later).
                  OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Google sign-in is not implemented yet.',
                            ),
                          ),
                        );
                    },
                    child: const Text('Continue with Google'),
                  ),

                  // Create account
                  TextButton(
                    onPressed: () async {
                      final created = await Navigator.of(context).push<bool>(
                        MaterialPageRoute<bool>(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );

                      if (!context.mounted) return;

                      if (created == true) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Account created! Please sign in.'),
                          ),
                        );
                      }
                    },
                    child: const Text('Create an account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
