import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Live Firebase configuration for project `gifting-app-a790f`.
class DefaultFirebaseOptions {
  /// Target Firestore database ID (`(default)` for Standard, or named ID for Enterprise).
  static const String firestoreDatabaseId = String.fromEnvironment(
    'FIRESTORE_DATABASE_ID',
    defaultValue: '(default)',
  );

  /// True when live Firebase project credentials are configured.
  static bool get isConfigured => currentPlatform.apiKey.isNotEmpty;

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyByNtfgZEv3tacpEfNsJdA_zRXv4hEl1Ow',
    appId: '1:234360714102:web:c25671cf9d8124d8444057',
    messagingSenderId: '234360714102',
    projectId: 'gifting-app-a790f',
    authDomain: 'gifting-app-a790f.firebaseapp.com',
    storageBucket: 'gifting-app-a790f.firebasestorage.app',
    measurementId: 'G-WQRLZTJPHT',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCZzzyK6wy2QNYbNhNCvTwQKP0I0606_1Q',
    appId: '1:234360714102:android:82884ffb0a3013dc444057',
    messagingSenderId: '234360714102',
    projectId: 'gifting-app-a790f',
    storageBucket: 'gifting-app-a790f.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAnMp24UhywCSnnC98lcNFhkXjONaiooJc',
    appId: '1:234360714102:ios:3d13b9fa6300c736444057',
    messagingSenderId: '234360714102',
    projectId: 'gifting-app-a790f',
    storageBucket: 'gifting-app-a790f.firebasestorage.app',
    iosBundleId: 'com.giftmountain.giftMountain',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyByNtfgZEv3tacpEfNsJdA_zRXv4hEl1Ow',
    appId: '1:234360714102:web:c25671cf9d8124d8444057',
    messagingSenderId: '234360714102',
    projectId: 'gifting-app-a790f',
    authDomain: 'gifting-app-a790f.firebaseapp.com',
    storageBucket: 'gifting-app-a790f.firebasestorage.app',
    measurementId: 'G-WQRLZTJPHT',
  );
}
