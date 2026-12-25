// AOS26: Phone alerts, through Firebase (#184). Android itself shows one that
// arrives while the app is closed or in the background; while the app is open it
// shows nothing.

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';

/// Every call throws a FirebaseException when Google can't be reached.
abstract class PhoneAlertService {
  /// Asks once or twice; after that Android remembers a no by itself.
  Future<void> askPermission();

  /// What the server sends this phone's alerts to. Made when there is none.
  Future<String?> token();

  /// No alert reaches the token any more. Does nothing when there is none.
  Future<void> endToken();

  /// Takes away the alerts that Android still shows. Works without internet.
  Future<void> clearShown();

  /// The data of pressed alerts, also of the one that opened the app. What it
  /// may hold: Routes.forAlert.
  Stream<Map<String, dynamic>> get pressed;
}

class FirebasePhoneAlertService implements PhoneAlertService {
  late final Future<FirebaseMessaging> _messaging = _start();

  Future<FirebaseMessaging> _start() async {
    await Firebase.initializeApp(); // reads android/app/google-services.json
    return FirebaseMessaging.instance;
  }

  @override
  Future<void> askPermission() async => (await _messaging).requestPermission();

  // Deprecated for Firebase's new installation ids, but the server sends to
  // tokens, and Firebase turns tokens off once an app uses the new ids.
  @override
  // ignore: deprecated_member_use
  Future<String?> token() async => (await _messaging).getToken();

  @override
  // ignore: deprecated_member_use
  Future<void> endToken() async => (await _messaging).deleteToken();

  @override
  Future<void> clearShown() => const MethodChannel('aos26/alerts').invokeMethod('clearShown'); // MainActivity.kt

  @override
  Stream<Map<String, dynamic>> get pressed async* {
    final messaging = await _messaging;
    if (await messaging.getInitialMessage() case final alert?) yield alert.data;
    yield* FirebaseMessaging.onMessageOpenedApp.map((alert) => alert.data);
  }
}
