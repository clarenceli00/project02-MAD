import 'package:flutter/material.dart';

import '../features/auth/auth_gate.dart';

class BeastModeApp extends StatelessWidget {
  const BeastModeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(title: 'Beast Mode', home: AuthGate());
  }
}
