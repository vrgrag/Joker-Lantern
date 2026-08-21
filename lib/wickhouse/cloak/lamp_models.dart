/// Which surface this install has settled on.
enum LampRoute {
  /// The app itself.
  house('house'),

  /// Remote content.
  glass('glass'),

  /// Nothing decided yet — the first launch has not had an answer.
  unset('unset');

  const LampRoute(this.stored);

  final String stored;

  static LampRoute parse(String? value) => switch (value) {
    'house' => LampRoute.house,
    'glass' => LampRoute.glass,
    _ => LampRoute.unset,
  };
}

/// Answer from the settings host.
class CourierReply {
  const CourierReply({
    required this.accepted,
    this.address,
    this.expiresAt,
    this.note,
  });

  const CourierReply.refused([this.note])
    : accepted = false,
      address = null,
      expiresAt = null;

  factory CourierReply.fromJson(Map<String, dynamic> json) {
    final ok = json['ok'];
    final raw = json['url'];
    final expires = json['expires'];
    return CourierReply(
      accepted: ok == true,
      address: raw is String && raw.trim().isNotEmpty ? raw.trim() : null,
      expiresAt: expires is int
          ? expires
          : (expires is String ? int.tryParse(expires) : null),
      note: json['message'] is String ? json['message'] as String : null,
    );
  }

  final bool accepted;
  final String? address;
  final int? expiresAt;
  final String? note;

  bool get hasAddress => accepted && (address?.isNotEmpty ?? false);
}

/// Where the launch sequence decided to send the user.
sealed class LampStop {
  const LampStop();
}

/// Straight into the app.
class HouseStop extends LampStop {
  const HouseStop();
}

/// Remote content at [address].
class GlassStop extends LampStop {
  const GlassStop(this.address, {this.coldTap = false});

  final String address;

  /// True when this came from tapping a notification on a killed app, which
  /// needs the deferred viewport treatment.
  final bool coldTap;
}

/// No usable connection, and nothing cached to fall back to.
class DarkStop extends LampStop {
  const DarkStop();
}
