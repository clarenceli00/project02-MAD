import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_validation.dart';
import 'auth_repository.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers for the registration form.
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  // Firebase Authentication service.
  final _auth = AuthRepository();

  // Loading and error states.
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Register a new user with Firebase.
  Future<void> _register() async {
    // Check the form before registering.
    if (!_formKey.currentState!.validate() || _isLoading) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Create a new Firebase account.
      await _auth.register(
        _emailController.text.trim(),
        _passwordController.text,
      );

      // Firebase automatically signs in a new user.
      // For now, sign out and return to the login screen.
      await _auth.signOut();

      if (!mounted) return;

      // Return true to tell the Sign In screen
      // that registration was successful.
      Navigator.of(context).pop(true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        if (e.code == 'email-already-in-use') {
          _errorMessage = 'This email is already registered.';
        } else if (e.code == 'weak-password') {
          _errorMessage = 'Please use a stronger password.';
        } else if (e.code == 'invalid-email') {
          _errorMessage = 'Please enter a valid email address.';
        } else if (e.code == 'network-request-failed') {
          _errorMessage = 'Check your internet connection.';
        } else {
          _errorMessage = e.message ?? 'Registration failed.';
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
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              // Email address
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email address'),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                validator: validateEmail,
              ),

              // Password
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator: (value) {
                  if (value == null || value.length < 6) {
                    return 'Use at least 6 characters.';
                  }
                  return null;
                },
              ),

              // Confirm password
              TextFormField(
                decoration: const InputDecoration(
                  labelText: 'Confirm password',
                ),
                obscureText: true,
                validator: (value) {
                  if (value != _passwordController.text) {
                    return 'Passwords must match.';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 24),

              // Display Firebase error messages.
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),

              // Create account button
              FilledButton(
                onPressed: _isLoading ? null : _register,
                child: Text(
                  _isLoading ? 'Creating account...' : 'Create account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
