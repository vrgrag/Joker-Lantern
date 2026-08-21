import 'dart:async';
import 'dart:io';

import 'cloak/lamp_models.dart';
import 'settings/lamp_settings.dart';
import 'wiring/chime_desk.dart';
import 'wiring/first_tap_trace.dart';
import 'wiring/glass_cabinet.dart';
import 'wiring/hush_log.dart';
import 'wiring/line_sense.dart';
import 'wiring/settings_courier.dart';
import 'wiring/torch_trail.dart';

/// Decides, once per launch, which surface the user should land on.
class LampConductor {
  LampConductor({
    required this.cabinet,
    required this.line,
    required this.trail,
    required this.courier,
    required this.chime,
    required this.armed,
  });

  final GlassCabinet cabinet;
  final LineSense line;
  final TorchTrail trail;
  final SettingsCourier courier;
  final ChimeDesk chime;
  final bool armed;

  bool get live => armed && LampSettings.remotePathArmed;

  Future<LampStop>? _inFlight;

  /// De-duplicates concurrent calls only — the launch screen can build twice
  /// and must not post twice. The memo is dropped when the run finishes, so a
  /// later retry from the offline screen re-runs the whole sequence instead of
  /// replaying a stale verdict.
  Future<LampStop> settle({void Function(double fraction)? onProgress}) {
    final report = onProgress ?? (_) {};
    return _inFlight ??= _settle(report).whenComplete(() => _inFlight = null);
  }

  Future<LampStop> _settle(void Function(double) report) async {
    if (!live) {
      hush(() => '[JL.LAMP] idle armed=$armed creds=${LampSettings.remotePathArmed}');
      report(1);
      return const HouseStop();
    }

    chime.onToken = _repostWithToken;

    // A tap that launched a terminated app outranks everything else, and must
    // be read before any of the slower work below can time it out.
    final tapped = await FirstTapTrace.take();
    if (tapped != null && tapped.isNotEmpty) {
      hush(() => '[JL.LAMP] cold tap');
      // Firebase would happily re-report the same tap through
      // getInitialMessage on this run; suppressing it here prevents the URL
      // from being parked and replayed on the next clean launch.
      chime.suppressInitialMessage();
      await cabinet.settleRoute(LampRoute.glass);
      await cabinet.takeWaiting();
      unawaited(_catchUpInBackground());
      report(1);
      return GlassStop(tapped, coldTap: true);
    }

    report(0.1);
    hush(() => '[JL.LAMP] route=${cabinet.route}');
    return switch (cabinet.route) {
      LampRoute.unset => _firstRun(report),
      LampRoute.glass => _returningGlass(report),
      LampRoute.house => _returningHouse(report),
    };
  }

  /// First launch. Nothing that touches the network may start before both link
  /// checks pass: an attribution SDK opened without a route out caches an empty
  /// conversion for the rest of the process and puts the prompt on top of the
  /// offline screen.
  Future<LampStop> _firstRun(void Function(double) report) async {
    if (!await line.hasLink()) {
      hush(() => '[JL.LAMP] first: no link');
      return const DarkStop();
    }
    report(0.24);

    if (!await line.canReach()) {
      hush(() => '[JL.LAMP] first: unreachable');
      return const DarkStop();
    }
    report(0.4);

    // The prompt is what the user expects to see first; registration has no
    // reason to delay it, so the two run together.
    await Future.wait<void>(<Future<void>>[
      trail.requestConsent(),
      _warmChimeQuietly(),
    ]);
    report(0.56);

    await trail.awaitSignals();
    report(0.78);

    final reply = await _ask();
    report(1);

    if (reply.hasAddress) {
      await cabinet.settleRoute(LampRoute.glass);
      return GlassStop(reply.address!);
    }

    // Only a real answer commits the app path. A failed request leaves the
    // route unset so a later online launch can still be routed.
    if (reply.note == 'unreachable' || reply.note == 'not_armed') {
      hush(() => '[JL.LAMP] first: no answer, staying unset');
      return const DarkStop();
    }
    await cabinet.settleRoute(LampRoute.house);
    return const HouseStop();
  }

  Future<LampStop> _returningGlass(void Function(double) report) async {
    if (!await line.hasLink()) return const DarkStop();

    final waiting = await cabinet.takeWaiting();
    if (waiting != null && waiting.isNotEmpty) {
      report(1);
      return GlassStop(waiting);
    }

    final remembered = await cabinet.readAddress();
    if (remembered != null && !cabinet.addressStale) {
      report(1);
      return GlassStop(remembered);
    }
    report(0.35);

    await Future.wait<void>(<Future<void>>[
      trail.requestConsent(),
      _warmChimeQuietly(),
    ]);
    if (!await line.canReach()) {
      // Last known good beats a blank screen.
      if (remembered != null) return GlassStop(remembered);
      return const DarkStop();
    }
    report(0.66);

    await trail.awaitSignals(
      installCeiling: const Duration(seconds: 4),
    );
    final reply = await _ask();
    report(1);

    if (reply.hasAddress) return GlassStop(reply.address!);
    if (remembered != null) return GlassStop(remembered);
    return const DarkStop();
  }

  /// A returning app-path user is re-checked, because the host may only start
  /// answering later. Offline simply carries on into the app.
  Future<LampStop> _returningHouse(void Function(double) report) async {
    if (!await line.hasLink()) {
      report(1);
      return const HouseStop();
    }
    report(0.4);

    await Future.wait<void>(<Future<void>>[
      trail.requestConsent(),
      _warmChimeQuietly(),
    ]);
    if (!await line.canReach()) {
      report(1);
      return const HouseStop();
    }
    report(0.62);

    await trail.awaitSignals();
    final reply = await _ask();
    report(1);

    if (!reply.hasAddress) return const HouseStop();
    hush(() => '[JL.LAMP] house → glass');
    await cabinet.settleRoute(LampRoute.glass);
    return GlassStop(reply.address!);
  }

  Future<CourierReply> _ask({String? token}) async {
    final body = await trail.compose(
      locale: Platform.localeName.replaceAll('-', '_'),
      chimeToken: token ?? chime.token,
    );
    return courier.ask(body);
  }

  Future<void> _warmChimeQuietly() async {
    try {
      await chime.warm();
    } catch (error) {
      hush(() => '[JL.CHIME] warm failed: $error');
    }
  }

  /// After a cold tap the user is already reading the content; attribution and
  /// the settings call still need to happen, just not in their way.
  Future<void> _catchUpInBackground() async {
    try {
      await Future.wait<void>(<Future<void>>[
        _warmChimeQuietly(),
        trail.awaitSignals(),
      ]);
      await _ask();
    } catch (_) {}
  }

  /// The token can appear after the first request has already gone out.
  Future<void> _repostWithToken(String token) async {
    try {
      await _ask(token: token);
    } catch (_) {}
  }
}
