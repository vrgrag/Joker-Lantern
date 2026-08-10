import 'package:flutter/material.dart';

/// Raw brand colours sampled from the Joker Lantern artwork.
///
/// Nothing in the UI reads these directly — they are composed into semantic
/// roles by [LanternTheme]. Keeping the raw ramp separate makes it possible to
/// add a light theme without duplicating hex values.
abstract final class AppPalette {
  // Night — the carnival tent interior.
  static const midnight = Color(0xFF120817);
  static const plum = Color(0xFF1D0D28);
  static const plumRaised = Color(0xFF2A1338);
  static const plumHigh = Color(0xFF3A1C4C);
  static const royalPurple = Color(0xFF5A2478);

  // Gold — filigree, glow, accents.
  static const goldDeep = Color(0xFF9C6B22);
  static const gold = Color(0xFFE0AE4A);
  static const goldBright = Color(0xFFFFDA8E);
  static const glow = Color(0xFFFFB444);

  // Crimson — ribbons, jester silks.
  static const crimsonDeep = Color(0xFF6B0F22);
  static const crimson = Color(0xFFA81B38);
  static const magenta = Color(0xFFD32B7C);

  // Day — parchment and playbill ink.
  static const parchment = Color(0xFFF7F0E3);
  static const parchmentRaised = Color(0xFFFFFBF3);
  static const parchmentSunken = Color(0xFFEDE2CE);
  static const ink = Color(0xFF241228);
  static const inkMuted = Color(0xFF6B5872);

  // Text on night.
  static const cream = Color(0xFFF3E9DC);
  static const creamMuted = Color(0xFFBBA6C4);
  static const creamFaint = Color(0xFF7E6A88);

  // Feedback.
  static const success = Color(0xFF4FA97B);
  static const warning = Color(0xFFE0952F);
  static const danger = Color(0xFFD2465A);
}
