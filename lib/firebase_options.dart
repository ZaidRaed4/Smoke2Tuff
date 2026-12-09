import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => throw UnsupportedError('Smoke2Tuff runs on Android, iOS and web.'),
    };
  }

  static const _apiKey = 'AIzaSyAfSTQrjUUupCTcboS5E4qPgRE_8c682Vc';
  static const _projectId = 'smoke2tuff-8dfde';
  static const _senderId = '380195130287';
  static const _bucket = 'smoke2tuff-8dfde.firebasestorage.app';

  static const web = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:380195130287:web:6dd2d86c7e273500957d5a',
    messagingSenderId: _senderId,
    projectId: _projectId,
    authDomain: 'smoke2tuff-8dfde.firebaseapp.com',
    storageBucket: _bucket,
  );

  static const android = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:380195130287:android:b491fa14af904d15957d5a',
    messagingSenderId: _senderId,
    projectId: _projectId,
    storageBucket: _bucket,
  );

  static const ios = FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:380195130287:ios:e5e72567b64c0705957d5a',
    messagingSenderId: _senderId,
    projectId: _projectId,
    storageBucket: _bucket,
    iosBundleId: 'com.smoke2tuff.smoke2tuff',
  );
}
