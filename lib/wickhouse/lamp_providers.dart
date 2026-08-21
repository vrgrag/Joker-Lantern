import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cloak/lamp_models.dart';
import 'lamp_conductor.dart';
import 'settings/lamp_settings.dart';
import 'wiring/chime_desk.dart';
import 'wiring/glass_cabinet.dart';
import 'wiring/line_sense.dart';
import 'wiring/settings_courier.dart';
import 'wiring/torch_trail.dart';
import 'wiring/visitor_voice.dart';

/// Overridden at start-up: true only once the messaging back end is up on a
/// platform that supports this path. Tests and other platforms leave it false,
/// which keeps the whole thing dormant.
final remoteArmedProvider = Provider<bool>((ref) => false);

final glassCabinetProvider = Provider<GlassCabinet>((ref) => GlassCabinet());

final lineSenseProvider = Provider<LineSense>((ref) => LineSense());

final visitorVoiceProvider = Provider<VisitorVoice>((ref) {
  final voice = VisitorVoice();
  ref.onDispose(voice.close);
  return voice;
});

final torchTrailProvider = Provider<TorchTrail>(
  (ref) => TorchTrail(ref.watch(visitorVoiceProvider)),
);

final settingsCourierProvider = Provider<SettingsCourier>(
  (ref) => SettingsCourier(
    ref.watch(visitorVoiceProvider),
    ref.watch(glassCabinetProvider),
  ),
);

final chimeDeskProvider = Provider<ChimeDesk>(
  (ref) => ChimeDesk(
    ref.watch(glassCabinetProvider),
    armed: ref.watch(remoteArmedProvider),
  ),
);

final lampConductorProvider = Provider<LampConductor>(
  (ref) => LampConductor(
    cabinet: ref.watch(glassCabinetProvider),
    line: ref.watch(lineSenseProvider),
    trail: ref.watch(torchTrailProvider),
    courier: ref.watch(settingsCourierProvider),
    chime: ref.watch(chimeDeskProvider),
    armed: ref.watch(remoteArmedProvider),
  ),
);

/// Where start-up decided to go. Null until the launch sequence has run, which
/// is also the state every test sees.
final lampVerdictProvider = StateProvider<LampStop?>((ref) => null);

/// True when the credentials needed for this path are present in the build.
bool get lampCredentialsPresent => LampSettings.remotePathArmed;
