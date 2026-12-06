import 'package:flutter/material.dart';

import '../../app/app_shell.dart';
import 'register_screen.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen({super.key});

  void _openHome(BuildContext context) {
    // TODO: Validate and submit email/password through AuthRepository.
    // TODO: Show loading and inline errors during Firebase sign-in.
    // TODO: Let AuthGate open AppShell after authentication succeeds.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const AppShell()),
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
                  const TextField(
                    decoration: InputDecoration(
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
                  const SizedBox(height: 24),
                  const Text('Preview mode. You can leave both fields blank.'),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => _openHome(context),
                    child: const Text('Sign in'),
                  ),
                  // TODO: Add password reset and social sign-in actions.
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
