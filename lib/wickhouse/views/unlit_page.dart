import 'package:flutter/material.dart';

import '../../core/platform/orientation_policy.dart';
import '../wiring/line_sense.dart';
import 'glass_art.dart';

/// Shown when there is no usable connection.
///
/// Retry confirms the link is genuinely back before it does anything, so the
/// screen cannot be dismissed into a blank one.
class UnlitPage extends StatefulWidget {
  const UnlitPage({
    super.key,
    required this.line,
    this.rebuild,
    this.onRestart,
  }) : assert(
         rebuild != null || onRestart != null,
         'Retry has to lead somewhere',
       );

  final LineSense line;

  /// Builds the screen to return to.
  ///
  /// A builder rather than a callback so the navigation runs on this screen's
  /// own context — capturing the caller's throws once that widget is gone,
  /// which is exactly what happens when the content view hands over to here.
  final WidgetBuilder? rebuild;

  /// Used instead of [rebuild] when the surrounding router owns the transition
  /// and this screen must not push anything itself.
  final VoidCallback? onRestart;

  @override
  State<UnlitPage> createState() => _UnlitPageState();
}

class _UnlitPageState extends State<UnlitPage> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The launch screen locks portrait on its way out, so this has to be undone
    // or the screen is stuck upright.
    OrientationPolicy.allowAll();
  }

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);

    final back = await widget.line.hasLink() && await widget.line.canReach();
    if (!mounted) return;
    if (!back) {
      setState(() => _busy = false);
      return;
    }

    final rebuild = widget.rebuild;
    if (rebuild != null) {
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: rebuild));
      return;
    }
    widget.onRestart!.call();
  }

  @override
  Widget build(BuildContext context) {
    return GlassArtScaffold(
      portraitArt: GlassArt.unlitPortrait,
      landscapeArt: GlassArt.unlitLandscape,
      builder: (context, portrait) => GlassActionBar(
        portrait: portrait,
        children: [
          GlassButton(
            label: 'Retry',
            portrait: portrait,
            busy: _busy,
            onPressed: _retry,
          ),
        ],
      ),
    );
  }
}
