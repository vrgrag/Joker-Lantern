import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/image_decoding.dart';
import 'cloak/lamp_models.dart';
import 'lamp_providers.dart';
import 'views/glass_art.dart';
import 'wiring/hush_log.dart';

/// Boot-step body that decides which surface the launch hands over to.
///
/// The step runs inside the launch controller, which means it can report real
/// progress into the shared bar rather than pretending to work while the whole
/// pipeline stalls. The verdict is stored in [lampVerdictProvider], and the
/// router reads it from there without knowing this step exists.
Future<void> lampGateStep(
  Ref ref,
  void Function(double fraction) report,
) async {
  final conductor = ref.read(lampConductorProvider);
  final cabinet = ref.read(glassCabinetProvider);
  await cabinet.open();

  if (!conductor.live) {
    hush(() => '[JL.GATE] dormant');
    ref.read(lampVerdictProvider.notifier).state = const HouseStop();
    report(1);
    return;
  }

  // Prepare the two full-screen artworks in the same cache as the launch art,
  // so a hand-over never paints a black frame on the way to itself.
  unawaited(_warmArt(ref));

  final stop = await conductor.settle(onProgress: report);
  ref.read(lampVerdictProvider.notifier).state = stop;
  hush(() => '[JL.GATE] stop=${stop.runtimeType}');
}

Future<void> _warmArt(Ref ref) async {
  try {
    await Future.wait<void>(<Future<void>>[
      decodeImage(const AssetImage(GlassArt.chimePortrait)),
      decodeImage(const AssetImage(GlassArt.chimeLandscape)),
      decodeImage(const AssetImage(GlassArt.unlitPortrait)),
      decodeImage(const AssetImage(GlassArt.unlitLandscape)),
    ]);
  } catch (_) {
    // A missing artwork must not stall the launch; the artless screen still
    // has legible controls over a solid background.
  }
}

/// Unawaited helper — signals fire-and-forget without needing to import
/// dart:async at every call site inside this file.
