import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';

/// Top-level background handler required by Firebase Cloud Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (_) {}
  debugPrint(
    '[FCM Background] id=${message.messageId} title=${message.notification?.title} data=${message.data}',
  );
}

/// Centralized Firebase Cloud Messaging + Local Notifications service.
class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  static const String _channelId = 'prepeer_notifications';
  static const String _channelName = 'PrePeer Session & Chat Alerts';
  static const String _channelDesc =
      'Push notifications for bookings, reschedules, and chat messages.';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String? _currentToken;
  String? _currentUid;
  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _fgSub;
  StreamSubscription<RemoteMessage>? _tapSub;

  /// Optional callback invoked when a notification is tapped (foreground,
  /// background, or terminated). Receives the notification payload map.
  void Function(Map<String, dynamic> data)? onNotificationTap;

  String? get currentToken => _currentToken;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // 1. Initialize local notifications for foreground popups.
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) {
          try {
            final map = jsonDecode(payload) as Map<String, dynamic>;
            onNotificationTap?.call(map);
          } catch (_) {
            onNotificationTap?.call({'type': payload});
          }
        }
      },
    );

    // 2. Create high-importance Android notification channel.
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
        ),
      );
      await androidPlugin.requestNotificationsPermission();
    }

    // 3. Request FCM permission (iOS, macOS, web, Android 13+).
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 4. Retrieve initial token and listen for refreshes.
    try {
      // ignore: deprecated_member_use
      _currentToken = await messaging.getToken();
      if (_currentToken != null && _currentUid != null) {
        await _saveTokenToFirestore(_currentUid!, _currentToken!);
      }
    } catch (e) {
      debugPrint('[FCM] Failed to get token: $e');
    }

    // ignore: deprecated_member_use
    _tokenSub = messaging.onTokenRefresh.listen((newToken) async {
      _currentToken = newToken;
      if (_currentUid != null) {
        await _saveTokenToFirestore(_currentUid!, newToken);
      }
    });

    // 5. Foreground messages -> show local popup.
    _fgSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final title = message.notification?.title ??
          (message.data['title'] as String?) ??
          'PrePeer Update';
      final body = message.notification?.body ??
          (message.data['body'] as String?) ??
          '';
      showLocalNotification(
        title: title,
        body: body,
        data: message.data,
      );
    });

    // 6. Background notification tap.
    _tapSub = FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
      onNotificationTap?.call(msg.data);
    });

    // 7. Terminated-state notification tap.
    try {
      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        onNotificationTap?.call(initialMsg.data);
      }
    } catch (_) {}
  }

  /// Associates the signed-in user with this device's FCM token in Firestore.
  Future<void> bindUser(String uid) async {
    _currentUid = uid;
    await initialize();
    final token = _currentToken ?? await _safeGetToken();
    if (token != null) {
      await _saveTokenToFirestore(uid, token);
    }
  }

  Future<String?> _safeGetToken() async {
    try {
      // ignore: deprecated_member_use
      _currentToken = await FirebaseMessaging.instance.getToken();
      return _currentToken;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveTokenToFirestore(String uid, String token) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {
          'fcmToken': token,
          'fcmTokenUpdatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } catch (e) {
      debugPrint('[FCM] Could not save token to users/$uid: $e');
    }
  }

  /// Displays a local notification popup (used for foreground FCM messages and
  /// in-app academic/booking events).
  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      if (Firebase.apps.isEmpty) return;
      if (!_initialized) {
        await initialize();
      }
      final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: data == null ? null : jsonEncode(data),
      );
    } catch (e) {
      debugPrint('[FCM] Local notification error: $e');
    }
  }

  /// Records a notification event in Firestore (`notifications` collection)
  /// and triggers a local foreground popup so the user sees instant feedback.
  Future<void> notifyEvent({
    required String type,
    required String title,
    required String body,
    String? targetUid,
    Map<String, dynamic>? extra,
  }) async {
    final payload = <String, dynamic>{
      'type': type,
      'title': title,
      'body': body,
      ...?extra,
    };

    await showLocalNotification(title: title, body: body, data: payload);

    if (Firebase.apps.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'type': type,
        'title': title,
        'body': body,
        'targetUid': targetUid ?? 'all',
        'senderUid': _currentUid ?? '',
        'data': payload,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('[FCM] Could not log notification event: $e');
    }
  }

  void dispose() {
    _tokenSub?.cancel();
    _fgSub?.cancel();
    _tapSub?.cancel();
  }
}
