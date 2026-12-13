import 'package:flutter/material.dart';

import '../../app/app_shell.dart';
import 'password_reset_screen.dart';
import 'register_screen.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _openHome(BuildContext context) {
    // TODO: Validate and submit email/password through AuthRepository.
    // TODO: Show loading and inline errors during Firebase sign-in.
    // TODO: Let AuthGate open AppShell after authentication succeeds.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (homeContext) => AppShell(
          onSignOut: () {
            Navigator.of(homeContext).pushAndRemoveUntil<void>(
              MaterialPageRoute<void>(builder: (_) => const SignInScreen()),
              (_) => false,
            );
          },
        ),
      ),
    );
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
                  const TextField(
                    decoration: InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: () {
                        final email = _email.text.trim();
                        Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => PasswordResetScreen(email: email),
                          ),
                        );
                      },
                      child: const Text('Forgot password?'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text('Preview mode. You can leave both fields blank.'),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => _openHome(context),
                    child: const Text('Sign in'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      // TODO: Start Google sign-in through AuthRepository.
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Google sign-in requires Firebase Auth.',
                            ),
                          ),
                        );
                    },
                    child: const Text('Continue with Google'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const RegisterScreen(),
                        ),
                      );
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
