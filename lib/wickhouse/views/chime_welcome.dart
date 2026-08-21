import 'package:flutter/material.dart';

import '../../core/platform/orientation_policy.dart';
import '../wiring/chime_desk.dart';
import '../wiring/glass_cabinet.dart';
import 'glass_art.dart';

/// Offers notifications before the content opens.
///
/// Both answers continue to [onDone]; declining only sets a snooze.
class ChimeWelcome extends StatefulWidget {
  const ChimeWelcome({
    super.key,
    required this.cabinet,
    required this.chime,
    required this.onDone,
  });

  final GlassCabinet cabinet;
  final ChimeDesk chime;
  final VoidCallback onDone;

  @override
  State<ChimeWelcome> createState() => _ChimeWelcomeState();
}

class _ChimeWelcomeState extends State<ChimeWelcome> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    OrientationPolicy.allowAll();
  }

  Future<void> _accept() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.chime.invite();
    } finally {
      if (mounted) widget.onDone();
    }
  }

  Future<void> _later() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.cabinet.snoozeChime();
    if (mounted) widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    return GlassArtScaffold(
      portraitArt: GlassArt.chimePortrait,
      landscapeArt: GlassArt.chimeLandscape,
      builder: (context, portrait) => GlassActionBar(
        portrait: portrait,
        children: [
          GlassButton(
            label: 'Allow',
            portrait: portrait,
            busy: _busy,
            onPressed: _accept,
          ),
          GlassButton(
            label: 'Skip',
            portrait: portrait,
            quiet: true,
            onPressed: _later,
          ),
        ],
      ),
    );
  }
}
