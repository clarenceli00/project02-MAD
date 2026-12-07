import 'package:flutter/material.dart';

import 'auth_validation.dart';

class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key, this.email = ''});

  final String email;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _form = GlobalKey<FormState>();
  bool _showPreviewStatus = false;

  void _submit() {
    if (!_form.currentState!.validate()) return;
    // TODO: Request a reset email through AuthRepository and handle the response.
    setState(() => _showPreviewStatus = true);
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
                    TextFormField(
                      initialValue: widget.email,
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
                        if (_showPreviewStatus) {
                          setState(() => _showPreviewStatus = false);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _submit,
                      child: const Text('Send Reset Link'),
                    ),
                    if (_showPreviewStatus) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: const Text(
                          'Reset email delivery requires Firebase Auth.',
                        ),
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
