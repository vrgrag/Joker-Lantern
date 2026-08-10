import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/audio/sound_service.dart';
import '../core/theme/lantern_theme.dart';
import '../core/widgets/lantern_rail.dart';
import 'sections.dart';

/// Hosts the four section branches and the rail that switches between them.
///
/// Each branch keeps its own navigation stack, so moving away from a festival
/// you were reading and coming back returns you to it rather than to the top
/// of the section.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _select(WidgetRef ref, int index) {
    ref.read(soundServiceProvider).click();
    // Tapping the section you are already in returns to its root, which is the
    // fastest way out of a deep stack.
    shell.goBranch(index, initialLocation: index == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      extendBody: true,
      body: shell,
      bottomNavigationBar: SafeArea(
        top: false,
        child: LanternRail(
          destinations: AppSection.destinations,
          currentIndex: shell.currentIndex,
          onSelect: (index) => _select(ref, index),
        ),
      ),
    );
  }
}
