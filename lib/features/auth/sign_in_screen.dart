import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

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

  // Sign in using a Google account.
  Future<void> _signInWithGoogle() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Open Google's sign-in window.
      await _auth.signInWithGoogle();

      // AuthGate automatically opens the home screen.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        if (e.code == 'popup-closed-by-user' ||
            e.code == 'cancelled-popup-request') {
          _errorMessage = 'Google sign-in was cancelled.';
        } else if (e.code == 'popup-blocked') {
          _errorMessage = 'Please allow popups in Chrome.';
        } else if (e.code == 'account-exists-with-different-credential') {
          _errorMessage =
              'An account already exists. Try your original sign-in method.';
        } else {
          _errorMessage = e.message ?? 'Google sign-in failed.';
        }
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _errorMessage = 'Could not sign in with Google.';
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
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  // Sign in using Firebase Authentication.
  Future<void> _openHome() async {
    if (_isLoading) return;

    // Make sure both fields are filled in.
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

      // AuthGate automatically opens AppShell
      // after Firebase signs in successfully.
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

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

                  // Display error messages.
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

                  // Google sign-in (to be implemented later).
                  OutlinedButton(
                    onPressed: _isLoading ? null : _signInWithGoogle,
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
