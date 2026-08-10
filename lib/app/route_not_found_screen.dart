import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/app_metrics.dart';
import '../core/theme/lantern_theme.dart';
import '../core/widgets/gilded_panel.dart';
import '../core/widgets/lantern_mark.dart';
import '../core/widgets/stage_background.dart';
import 'sections.dart';

/// Shown when a link points somewhere the app does not have.
///
/// It names the address that failed so a bad deep link can be reported
/// accurately, and always offers a way back into the app.
class RouteNotFoundScreen extends StatelessWidget {
  const RouteNotFoundScreen({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      body: StageBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: Insets.page,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LanternMark(size: 96),
                  Gap.vXl,
                  Text(
                    'Nothing at this address',
                    style: context.texts.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  Gap.vSm,
                  Text(
                    'The link you followed does not lead anywhere in Joker '
                    'Lantern.',
                    style: context.texts.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  Gap.vLg,
                  GildedPanel(
                    fill: t.surfaceSunken,
                    child: SelectableText(
                      location,
                      style: context.texts.bodySmall!.copyWith(
                        fontFamily: 'monospace',
                        color: t.textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  Gap.vXl,
                  FilledButton(
                    onPressed: () => context.go(AppSection.catalog.path),
                    child: const Text('Go to festivals'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
