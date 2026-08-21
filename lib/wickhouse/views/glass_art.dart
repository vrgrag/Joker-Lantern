import 'package:flutter/material.dart';

/// Artwork for the two full-screen shell screens, one file per orientation so
/// neither is ever stretched to fit.
abstract final class GlassArt {
  static const chimePortrait = 'assets/glasshouse/chime_portrait.webp';
  static const chimeLandscape = 'assets/glasshouse/chime_landscape.webp';
  static const unlitPortrait = 'assets/glasshouse/unlit_portrait.webp';
  static const unlitLandscape = 'assets/glasshouse/unlit_landscape.webp';
}

/// Full-bleed artwork with controls laid over the bottom of it.
class GlassArtScaffold extends StatelessWidget {
  const GlassArtScaffold({
    super.key,
    required this.portraitArt,
    required this.landscapeArt,
    required this.builder,
  });

  final String portraitArt;
  final String landscapeArt;
  final Widget Function(BuildContext context, bool portrait) builder;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C0514),
      body: OrientationBuilder(
        builder: (context, orientation) {
          final portrait = orientation == Orientation.portrait;
          return Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                portrait ? portraitArt : landscapeArt,
                fit: BoxFit.cover,
                // The art carries the whole screen, so it is worth the better
                // sampling.
                filterQuality: FilterQuality.high,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: Color(0xFF0C0514)),
              ),
              builder(context, portrait),
            ],
          );
        },
      ),
    );
  }
}

/// Bottom control strip.
///
/// Portrait stacks vertically inside a safe area. Landscape stripes the
/// buttons horizontally without a safe area — the notch inset applies to one
/// side only, and letting it through would push the row visibly off centre.
class GlassActionBar extends StatelessWidget {
  const GlassActionBar({
    super.key,
    required this.portrait,
    required this.children,
  });

  final bool portrait;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (portrait) {
      return SafeArea(
        child: Align(
          alignment: const Alignment(0, 0.86),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: 14),
                child,
              ],
            ],
          ),
        ),
      );
    }

    // Landscape row — no SafeArea, no MediaQuery padding, no Expanded. The
    // Row measures against the raw screen so the mid-line lands on the true
    // horizontal centre. Buttons are the same fixed width so the pair is
    // symmetric around it.
    return MediaQuery.removePadding(
      context: context,
      removeLeft: true,
      removeRight: true,
      removeTop: true,
      removeBottom: true,
      child: Align(
        alignment: const Alignment(0, 0.86),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (index, child) in children.indexed) ...[
              if (index > 0) const SizedBox(width: 14),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Large, legible button sized against the screen rather than its label, so it
/// never shrinks to a link on the darkest artwork.
class GlassButton extends StatelessWidget {
  const GlassButton({
    super.key,
    required this.label,
    required this.portrait,
    required this.onPressed,
    this.busy = false,
    this.quiet = false,
  });

  final String label;
  final bool portrait;
  final VoidCallback onPressed;
  final bool busy;

  /// A secondary action. It keeps the same shape and contrast as the primary
  /// one — the difference in weight comes from position and colour, never from
  /// turning it into faint text.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // Landscape width is half of what a stand-alone button would take, so a
    // pair sits side by side and still respects the outer safe insets. A lone
    // button in landscape then looks the same as either half.
    final width = portrait
        ? (size.width * 0.70).clamp(220.0, 380.0)
        : (size.width * 0.30).clamp(180.0, 260.0);

    final fill = quiet
        ? const LinearGradient(
            colors: [Color(0xFF3A2450), Color(0xFF241436)],
          )
        : const LinearGradient(
            colors: [Color(0xFFF0C463), Color(0xFFC98A2E)],
          );
    final ink = quiet ? const Color(0xFFF3E7D2) : const Color(0xFF23122F);

    return SizedBox(
      width: width,
      height: 58,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: fill,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 18,
              offset: Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: busy ? null : onPressed,
            child: Center(
              child: busy
                  ? SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        valueColor: AlwaysStoppedAnimation(ink),
                      ),
                    )
                  : Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                        // Pins the label to the box centre; the default line
                        // height leaves it drifting off the vertical middle.
                        height: 1.0,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
