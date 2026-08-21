import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/attribution/attribution_service.dart';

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

  runApp(const ProviderScope(child: JokerLanternApp()));

  // Attribution runs in the background after the first frame is rendered.
  // It never blocks start-up and never affects any app behaviour.
  AttributionService.start();
}
