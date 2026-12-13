import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'firebase_options.dart';
import 'features/photos/photo_storage_repository.dart';
import 'services/notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  const useEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
    defaultValue: false,
  );

  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  if (useEmulators) {
    final host = isAndroid ? '10.0.2.2' : '127.0.0.1';

    await FirebaseAuth.instance.useAuthEmulator(host, 9099);

    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);

    await PhotoStorageRepository.storage.useStorageEmulator(host, 9199);

    debugPrint(
      'Connected to Firebase Auth, Firestore, '
      'and Storage emulators',
    );
  } else if (isAndroid) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  runApp(const BeastModeApp());

  if (isAndroid && !useEmulators) {
    unawaited(NotificationService.instance.initialize());
  }
}
