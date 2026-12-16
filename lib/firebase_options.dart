// Firebase settings for PetPocket (project: petpocket-group44).
// Same file that `flutterfire configure` generates.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('PetPocket is not configured for web.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'PetPocket is not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA-gvx32OOhwrwCrJO_gFqLAmZ20pj_YPQ',
    appId: '1:114792707441:android:6d51303ee4f664206e32d0',
    messagingSenderId: '114792707441',
    projectId: 'petpocket-group44',
    storageBucket: 'petpocket-group44.firebasestorage.app',
  );

  // iOS app "PetPocket iOS" in Firebase (bundle id com.cs310group44.petpocket)
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyD3AES9Lp283V2av0Jp1A8_qelGEwLS7ks',
    appId: '1:114792707441:ios:a874bb9155e896306e32d0',
    messagingSenderId: '114792707441',
    projectId: 'petpocket-group44',
    storageBucket: 'petpocket-group44.firebasestorage.app',
    iosBundleId: 'com.cs310group44.petpocket',
  );
}