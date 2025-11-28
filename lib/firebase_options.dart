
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
        return windows;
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
    apiKey: 'AIzaSyAQLMpe_oGRjbmNu1c9A6kXGWDZ6lHG9sk',
    appId: '1:218319658641:web:651d9e4ee294b5d80fa930',
    messagingSenderId: '218319658641',
    projectId: 'lockmatedb-d9038',
    authDomain: 'lockmatedb-d9038.firebaseapp.com',
    databaseURL: 'https://lockmatedb-d9038-default-rtdb.firebaseio.com',
    storageBucket: 'lockmatedb-d9038.firebasestorage.app',
    measurementId: 'G-53HD1GX0FP',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB5NOB5ardHzCjF_2aeTuEXiGhrE7CC9XM',
    appId: '1:218319658641:android:dc6c9b3ebd051a3f0fa930',
    messagingSenderId: '218319658641',
    projectId: 'lockmatedb-d9038',
    databaseURL: 'https://lockmatedb-d9038-default-rtdb.firebaseio.com',
    storageBucket: 'lockmatedb-d9038.firebasestorage.app',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyAQLMpe_oGRjbmNu1c9A6kXGWDZ6lHG9sk',
    appId: '1:218319658641:web:ef1d73a093c4535e0fa930',
    messagingSenderId: '218319658641',
    projectId: 'lockmatedb-d9038',
    authDomain: 'lockmatedb-d9038.firebaseapp.com',
    databaseURL: 'https://lockmatedb-d9038-default-rtdb.firebaseio.com',
    storageBucket: 'lockmatedb-d9038.firebasestorage.app',
    measurementId: 'G-VZBTPDQ7YQ',
  );

}