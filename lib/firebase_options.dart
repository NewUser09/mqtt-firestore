import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;


class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for ios - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macos - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for windows - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAt9lWggiKoeGWur04Cv1JcLfTRk92lK5g',
    appId: '1:814225693398:web:01740def448cdad0a5c777',
    messagingSenderId: '814225693398',
    projectId: 'mqtt-client-app',
    authDomain: 'mqtt-client-app.firebaseapp.com',
    storageBucket: 'mqtt-client-app.firebasestorage.app',
    measurementId: 'G-89Y63NL985',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAyXd0dfOWDMX2hn0vWaW_aiVWPX0_9qa0',
    appId: '1:814225693398:android:9be9d58b0a159747a5c777',
    messagingSenderId: '814225693398',
    projectId: 'mqtt-client-app',
    storageBucket: 'mqtt-client-app.firebasestorage.app',
  );
}