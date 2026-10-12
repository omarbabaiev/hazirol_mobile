// File generated from Firebase console config (google-services.json / GoogleService-Info.plist).
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'DefaultFirebaseOptions have not been configured for web.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBSToAzP_lE5j6vzxoGnClTL7zs0zb6Zv8',
    appId: '1:928093175391:android:081736dd162475312525ea',
    messagingSenderId: '928093175391',
    projectId: 'hazirol-510816',
    storageBucket: 'hazirol-510816.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCr2GsVyOSviXBfYau_p1ug6GO3sbe7VSY',
    appId: '1:928093175391:ios:905f5d442071d9032525ea',
    messagingSenderId: '928093175391',
    projectId: 'hazirol-510816',
    storageBucket: 'hazirol-510816.firebasestorage.app',
    iosBundleId: 'com.hazirol.mobile',
  );
}
