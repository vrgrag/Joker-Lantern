import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


import 'app/app.dart';
import 'wickhouse/lamp_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Orientation is left open here on purpose: the launch screen supports both
  // orientations and applies the portrait lock itself on the way out. Locking
  // at start-up would rotate the device out from under the launch screen.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Optional path: bring up the messaging back end only on the platform that
  // hosts it and only when the credentials are baked into this build. Absent
  // either, the whole remote-content path stays dormant, and this file is
  // otherwise identical to before.
  var remoteArmed = Platform.isIOS && lampCredentialsPresent;
  if (remoteArmed) {
    try {
      await Firebase.initializeApp();
    } catch (error, stack) {
      // A failure here must not stop the app opening. Disarm the path so no
      // downstream code goes looking for a Firebase that is not there.
      remoteArmed = false;
      if (kDebugMode) {
        debugPrint('[JL.MAIN] firebase init failed: $error\n$stack');
      }
    }
  }

  runApp(
    ProviderScope(
      overrides: [remoteArmedProvider.overrideWithValue(remoteArmed)],
      child: const JokerLanternApp(),
    ),
  );
}
