import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../config/firebase_config.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static bool _localNotificationsInitialized = false;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
      _notificationSubscription;

  static const String _channelId = 'arkaza_channel';
  static const String _channelName = 'Arkaza Notifications';
  static const String _channelDescription = 'Notifications for Arkaza app';

  static Future<void> init() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    await _initializeLocalNotifications();

    final settingsResult = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    if (kDebugMode) {
      print(
          'Notification permission status: ${settingsResult.authorizationStatus}');
    }

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    FirebaseMessaging.onMessage.listen((message) {
      _showLocalNotification(message);
    });

    FirebaseMessaging.instance.onTokenRefresh.listen((token) async {
      await _updateUserFcmToken(token);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      if (kDebugMode) {
        print('Notification opened from background: ${message.messageId}');
      }
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      if (kDebugMode) {
        print(
            'Notification opened from terminated state: ${initialMessage.messageId}');
      }
    }
  }

  static Future<void> _initializeLocalNotifications() async {
    if (_localNotificationsInitialized) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        if (kDebugMode) {
          print('Notification tapped with payload: ${response.payload}');
        }
      },
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
          playSound: true,
        ),
      );
    }

    _localNotificationsInitialized = true;
  }

  static Future<void> showRemoteNotification(RemoteMessage message) async {
    await _initializeLocalNotifications();
    _showLocalNotification(message);
  }

  static Future<void> saveTokenForCurrentUser() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return;
    await _updateUserFcmToken(token);
  }

  static Future<void> removeTokenForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection(FirebaseConfig.usersCollection)
        .doc(user.uid)
        .set({'fcmToken': FieldValue.delete()}, SetOptions(merge: true));
  }

  static void startFirestoreListener(String userId) {
    stopFirestoreListener();
    _notificationSubscription = FirebaseFirestore.instance
        .collection(FirebaseConfig.notificationsCollection)
        .where('receiverId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type != DocumentChangeType.added) continue;
        final data = change.doc.data();
        if (data == null) continue;
        final title = (data['title'] as String?)?.trim() ?? 'New notification';
        final body = (data['body'] as String?)?.trim() ?? '';
        _showLocalNotificationFromData(title, body);
      }
    });
  }

  static void stopFirestoreListener() {
    _notificationSubscription?.cancel();
    _notificationSubscription = null;
  }

  static Future<void> _updateUserFcmToken(String token) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection(FirebaseConfig.usersCollection)
        .doc(user.uid)
        .set({'fcmToken': token}, SetOptions(merge: true));
  }

  static void _showLocalNotification(RemoteMessage message) {
    final notification = message.notification;
    final title = notification?.title ??
        message.data['title'] as String? ??
        'Notification';
    final body = notification?.body ?? message.data['body'] as String? ?? '';
    if (title.isEmpty && body.isEmpty) return;

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    _localNotifications.show(
      message.hashCode,
      title,
      body,
      NotificationDetails(android: androidDetails),
    );
  }

  static void _showLocalNotificationFromData(String title, String body) {
    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    _localNotifications.show(
      DateTime.now().microsecondsSinceEpoch.remainder(1000000),
      title,
      body,
      NotificationDetails(android: androidDetails),
    );
  }

  static Future<String?> getToken() async {
    return FirebaseMessaging.instance.getToken();
  }

  static Future<void> sendNotification({
    required String receiverId,
    required String title,
    required String body,
    required String type,
  }) async {
    if (receiverId.trim().isEmpty) return;

    final notification = {
      'title': title,
      'body': body,
      'type': type,
      'receiverId': receiverId,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    };

    await FirebaseFirestore.instance
        .collection(FirebaseConfig.notificationsCollection)
        .add(notification);
  }

  static Future<void> notifyAllCEOs({
    required String title,
    required String body,
    required String type,
  }) async {
    final query = await FirebaseFirestore.instance
        .collection(FirebaseConfig.usersCollection)
        .where('role', isEqualTo: 'CEO')
        .get();

    for (final doc in query.docs) {
      await sendNotification(
        receiverId: doc.id,
        title: title,
        body: body,
        type: type,
      );
    }
  }
}
