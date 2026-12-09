// Firebase bağlantı ayarları (flutterfire configure çıktısıyla aynı yapı).
// Değerler android/app/google-services.json dosyasından alındı.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Provaca şu an sadece Android için ayarlı.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('Provaca şu an sadece Android için ayarlı.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAzwOUiur1uCVfsgZW387PcmVg82b46LrU',
    appId: '1:1085639987935:android:41d15467180afa7a9b4f6a',
    messagingSenderId: '1085639987935',
    projectId: 'provaca',
    storageBucket: 'provaca.firebasestorage.app',
  );
}
