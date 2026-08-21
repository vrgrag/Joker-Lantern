import 'dart:convert';

import '../cloak/lamp_models.dart';
import '../settings/lamp_settings.dart';
import 'glass_cabinet.dart';
import 'hush_log.dart';
import 'visitor_voice.dart';

class SettingsCourier {
  SettingsCourier(this._voice, this._cabinet);

  final VisitorVoice _voice;
  final GlassCabinet _cabinet;

  Future<CourierReply> ask(Map<String, dynamic> body) async {
    if (!LampSettings.remotePathArmed) {
      return const CourierReply.refused('not_armed');
    }
    try {
      final response = await _voice
          .post(
            Uri.parse(LampSettings.settingsHost),
            headers: <String, String>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              // App identity travels as request headers rather than being
              // appended to the browser identity string. The bundle id is the
              // stable identifier the partner keys on for cashier routing.
              'X-Partner-App-Id': LampSettings.bundleId,
              'X-Partner-App-Name': LampSettings.appTitle,
            },
            body: jsonEncode(body),
          )
          .timeout(
            const Duration(seconds: LampSettings.settingsPostTimeoutSeconds),
          );

      hush(
        () =>
            '[JL.COURIER] ${response.statusCode} ${response.body}',
      );

      if (response.statusCode != 200) {
        return CourierReply.refused('http_${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return const CourierReply.refused('unreadable');

      final reply = CourierReply.fromJson(Map<String, dynamic>.from(decoded));
      if (reply.hasAddress) {
        await _cabinet.keepAddress(reply.address!, expiresAt: reply.expiresAt);
      }
      return reply;
    } catch (error) {
      hush(() => '[JL.COURIER] failed: $error');
      return const CourierReply.refused('unreachable');
    }
  }
}
