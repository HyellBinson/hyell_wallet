import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }

    throw UnsupportedError('Firebase is configured for Android only.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAgFysC-zGfKItKgEeXbas8GGiweoAbLqs',
    appId: '1:122965950198:android:56b233f01d56f7691836d7',
    messagingSenderId: '122965950198',
    projectId: 'hyell-wallet',
  );
}
