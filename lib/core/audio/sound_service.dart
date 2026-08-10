import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one instance every screen shares, so the two small players are created
/// once rather than per tap.
final soundServiceProvider = Provider<SoundService>((ref) {
  final service = SoundService();
  ref.onDispose(service.dispose);
  return service;
});

/// Plays the short interface sounds — a soft tap and a card-reveal chime.
///
/// Every call is wrapped so a missing codec or a busy audio session can never
/// interrupt a tap: the sound is a garnish, not a dependency. Playback honours
/// [enabled], which the app keeps in step with the user's setting, and uses the
/// `ambient` iOS category so it respects the ring/silent switch and mixes with
/// whatever music is already playing.
class SoundService {
  SoundService();

  static const _clickAsset = 'sounds/button_click.mp3';
  static const _revealAsset = 'sounds/card_reveal.mp3';

  final AudioPlayer _click = AudioPlayer(playerId: 'sfx_click');
  final AudioPlayer _reveal = AudioPlayer(playerId: 'sfx_reveal');

  bool enabled = true;
  bool _ready = false;

  /// Configures the audio session and pre-loads both clips so the first tap is
  /// not the one that pays for decoding. Called once during start-up.
  Future<void> warmUp() async {
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
      for (final player in [_click, _reveal]) {
        await player.setReleaseMode(ReleaseMode.stop);
      }
      await _click.setSource(AssetSource(_clickAsset));
      await _reveal.setSource(AssetSource(_revealAsset));
      _ready = true;
    } catch (error, stack) {
      debugPrint('SoundService warm-up failed: $error\n$stack');
    }
  }

  Future<void> click() => _play(_click, _clickAsset, 0.45);

  Future<void> reveal() => _play(_reveal, _revealAsset, 0.5);

  Future<void> _play(AudioPlayer player, String asset, double volume) async {
    if (!enabled || !_ready) return;
    try {
      await player.stop();
      await player.play(AssetSource(asset), volume: volume);
    } catch (_) {
      // A sound effect that fails must be inaudible, not fatal.
    }
  }

  Future<void> dispose() async {
    await _click.dispose();
    await _reveal.dispose();
  }
}
