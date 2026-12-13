import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'app/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize our Beast Mode Firebase project.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // For now, always use local emulators.
  final bool useEmulators = const bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  if (useEmulators) {
    // Android emulator uses a special localhost address.
    final host = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';

    // Connect Firebase Authentication to the emulator.
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);

    // Connect Cloud Firestore to the emulator.
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);

    debugPrint('Connected to local Firebase emulators');
  }

  // Start Clarence's existing application.
  runApp(const BeastModeApp());
}
