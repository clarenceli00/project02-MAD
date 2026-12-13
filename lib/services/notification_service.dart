import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class BeastNotification {
  const BeastNotification({
    required this.title,
    required this.body,
    this.screen,
  });

  final String title;
  final String body;
  final String? screen;
}

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String announcementsTopic = 'beast_mode_updates';

  final ValueNotifier<BeastNotification?> foregroundMessage =
      ValueNotifier<BeastNotification?>(null);

  final ValueNotifier<String?> requestedScreen = ValueNotifier<String?>(null);

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }

    _initialized = true;

    FirebaseMessaging.onMessage.listen((message) {
      final screen = _screenFromMessage(message);

      foregroundMessage.value = BeastNotification(
        title: message.notification?.title ?? 'Beast Mode',
        body: message.notification?.body ?? 'You have a new notification.',
        screen: screen,
      );
    });

    FirebaseMessaging.onMessageOpenedApp.listen(_handleOpenedMessage);

    final messaging = FirebaseMessaging.instance;

    messaging.onRegistered.listen(
      (String installationId) {
        if (kDebugMode) {
          debugPrint('Firebase Installation ID: $installationId');
        }
      },
      onError: (Object error) {
        debugPrint('FCM registration failed: $error');
      },
    );

    try {
      final initialMessage = await messaging.getInitialMessage();

      if (initialMessage != null) {
        _handleOpenedMessage(initialMessage);
      }

      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final authorized =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional;

      if (!authorized) {
        debugPrint('Notification permission not granted.');
        return;
      }

      await messaging.register();

      await messaging.subscribeToTopic(announcementsTopic);

      debugPrint('Subscribed to FCM topic: $announcementsTopic');
    } catch (error) {
      debugPrint('FCM initialization failed: $error');
    }
  }

  String? _screenFromMessage(RemoteMessage message) {
    final screen = message.data['screen'];

    if (screen == 'feed' || screen == 'challenges') {
      return screen;
    }

    return null;
  }

  void _handleOpenedMessage(RemoteMessage message) {
    final screen = _screenFromMessage(message);

    if (screen != null) {
      requestedScreen.value = screen;
    }
  }
}
