// TODO: Configure the Beast Mode MaterialApp, shared theme, and app title.
// Use AuthGate as the entry point after main.dart initializes Firebase.
import 'package:flutter/material.dart';

class BeastModeApp extends StatelessWidget {
  const BeastModeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Beast Mode',
      home: Scaffold(
        body: Center(child: Text('Workout Log')),
      ),
    );
  }
}