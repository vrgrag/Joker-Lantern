import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/audio/sound_service.dart';
import '../core/theme/app_theme.dart';
import '../features/settings/application/settings_providers.dart';
import 'router.dart';

class JokerLanternApp extends ConsumerWidget {
  const JokerLanternApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    // Keep the sound service in step with the preference. Reading it here means
    // the flag is correct before the first tap on any screen.
    ref.read(soundServiceProvider).enabled = settings.soundEnabled;

    return MaterialApp.router(
      title: 'Joker Lantern',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.day(),
      darkTheme: AppTheme.night(),
      themeMode: settings.themeMode,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final media = MediaQuery.of(context);

        // The in-app text size multiplies the system setting instead of
        // replacing it, so someone who has already enlarged text everywhere is
        // not quietly shrunk back to our idea of normal. The clamp keeps the
        // extremes from breaking layouts that cannot reflow any further.
        final system = media.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.6,
        );

        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(system.scale(1) * settings.textScale),
            // Honours the in-app switch through the same flag the platform
            // uses, so Flutter's own widgets go still without extra wiring.
            disableAnimations: media.disableAnimations || settings.reduceMotion,
          ),
          child: child!,
        );
      },
    );
  }
}
