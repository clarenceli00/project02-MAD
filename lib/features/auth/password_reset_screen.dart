import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'auth_repository.dart';
import 'auth_validation.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key, this.email = ''});

  final String email;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _form = GlobalKey<FormState>();

  // Email controller
  final _emailController = TextEditingController();

  // Firebase Authentication service
  final _auth = AuthRepository();

  // Loading and message states
  bool _isLoading = false;
  bool _showSuccess = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();

    // Use the email entered on the Sign In screen.
    _emailController.text = widget.email;
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // Send a password reset email.
  Future<void> _submit() async {
    if (_isLoading || !_form.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _showSuccess = false;
      _errorMessage = null;
    });

    try {
      // Request a password reset email from Firebase.
      await _auth.resetPassword(_emailController.text.trim());

      if (!mounted) return;

      setState(() {
        _showSuccess = true;
      });
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        if (e.code == 'user-not-found') {
          // Do not reveal whether an email is registered.
          _showSuccess = true;
        } else if (e.code == 'invalid-email') {
          _errorMessage = 'Please enter a valid email address.';
        } else if (e.code == 'too-many-requests') {
          _errorMessage = 'Too many requests. Try again later.';
        } else if (e.code == 'network-request-failed') {
          _errorMessage = 'Check your internet connection.';
        } else {
          _errorMessage = 'Could not process the request. Try again.';
        }
      });
    } catch (_) {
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
      appBar: AppBar(title: const Text('Reset Password')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Email address
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: 'Email address',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      autocorrect: false,
                      validator: validateEmail,
                      onFieldSubmitted: (_) => _submit(),
                      onChanged: (_) {
                        if (_showSuccess || _errorMessage != null) {
                          setState(() {
                            _showSuccess = false;
                            _errorMessage = null;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    // Send reset link button
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: Text(
                        _isLoading ? 'Sending...' : 'Send Reset Link',
                      ),
                    ),

                    // Firebase error message
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ],

                    // Successful request message
                    if (_showSuccess) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: const Text(
                          'If an account exists for this email, '
                          'a password reset link will be sent. '
                          'Please check your inbox and spam folder.',
                        ),
                      ),

                      const SizedBox(height: 8),

                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text('Back to Sign In'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
