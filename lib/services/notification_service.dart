import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// Runs when a notification arrives while the app is in the background
/// or closed. Android shows the notification itself, so nothing else is needed.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {}

class NotificationService {
  static const String _workerUrl =
      'https://hifz-notify.norahanibrahim92.workers.dev';

  /// Lets us show a SnackBar from anywhere in the app.
  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static StreamSubscription<String>? _refreshSub;

  /// After login: asks permission and saves this device's FCM token.
  static Future<void> registerDevice(String uid) async {
    try {
      await _messaging.requestPermission();
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(uid, token);

      // Google can change the token at any time; keep Firestore up to date
      await _refreshSub?.cancel();
      _refreshSub = _messaging.onTokenRefresh.listen((t) => _saveToken(uid, t));
    } catch (e) {
      debugPrint('FCM register failed: $e');
    }
  }

  /// Before logout: this device should stop getting the old user's notifications.
  static Future<void> unregisterDevice(String uid) async {
    try {
      await _refreshSub?.cancel();
      _refreshSub = null;
      final token = await _messaging.getToken();
      if (token != null) {
        await _db.collection('users').doc(uid).update({
          'fcmTokens': FieldValue.arrayRemove([token]),
        });
      }
    } catch (e) {
      debugPrint('FCM unregister failed: $e');
    }
  }

  /// arrayUnion adds the token only if it is not already in the list.
  static Future<void> _saveToken(String uid, String token) {
    return _db.collection('users').doc(uid).update({
      'fcmTokens': FieldValue.arrayUnion([token]),
    });
  }

  /// Android does not show notifications while the app is open,
  /// so they are shown as a SnackBar instead.
  static void listenInForeground() {
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification == null) return;
      messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text('${notification.title ?? ''}\n${notification.body ?? ''}'),
          duration: const Duration(seconds: 4),
        ),
      );
    });
  }

  /// Asks the Cloudflare Worker to notify the partner.
  /// A failed notification must never break the main action.
  static Future<void> notifyPartner({
    required String type,
    String? surahName,
    String? text,
  }) async {
    try {
      // Proves to the Worker who is sending
      final idToken = await FirebaseAuth.instance.currentUser?.getIdToken();
      if (idToken == null) return;

      final response = await http
          .post(
            Uri.parse(_workerUrl),
            headers: {
              'Authorization': 'Bearer $idToken',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'type': type,
              'surahName': surahName,
              'text': text,
            }),
          )
          .timeout(const Duration(seconds: 15));

      debugPrint('Notify result: ${response.statusCode} ${response.body}');
    } catch (e) {
      debugPrint('Notify failed: $e');
    }
  }
}