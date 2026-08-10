import 'package:flutter/material.dart';

import '../theme/app_metrics.dart';
import '../theme/lantern_theme.dart';
import 'marquee_heading.dart';
import 'stage_background.dart';

/// Shared page chrome for a top-level section.
///
/// Sections scroll under a heading that shrinks as the content moves, which
/// keeps the section name available without spending a fixed strip of the
/// screen on an app bar.
class SectionScaffold extends StatelessWidget {
  const SectionScaffold({
    super.key,
    required this.title,
    required this.eyebrow,
    required this.slivers,
    this.actions = const [],
    this.lightSource = const Alignment(0, -0.7),
    this.lanternCluster = false,
  });

  final String title;
  final String eyebrow;
  final List<Widget> slivers;
  final List<Widget> actions;
  final Alignment lightSource;

  /// Passed straight through to [StageBackground].
  final bool lanternCluster;

  @override
  Widget build(BuildContext context) {
    final t = context.lantern;

    return Scaffold(
      backgroundColor: t.canvas,
      extendBody: true,
      body: StageBackground(
        lightSource: lightSource,
        lanternCluster: lanternCluster,
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: Insets.page.copyWith(top: Gap.xl, bottom: Gap.lg),
                sliver: SliverToBoxAdapter(
                  child: MarqueeHeading(
                    eyebrow: eyebrow,
                    title: title,
                    trailing: actions.isEmpty
                        ? null
                        : Row(mainAxisSize: MainAxisSize.min, children: actions),
                  ),
                ),
              ),
              ...slivers,
              // Clears the floating rail so the last item is never trapped
              // underneath it.
              const SliverToBoxAdapter(child: SizedBox(height: 128)),
            ],
          ),
        ),
      ),
    );
  }
}
