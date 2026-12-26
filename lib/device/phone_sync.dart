import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';

import '../config.dart';
import 'device_service.dart';
import '../settings/app_settings.dart';
import 'native_bridge.dart';

/// Sends phone activity (app usage, chat notifications, call log) to the Sarthi backend
/// so she can answer questions like "who messaged me?" or "how long was I on YouTube?".
class PhoneSync {
  static DateTime? _last;

  static final _rel = RegExp(
    r'(message|msg|whatsapp|chat|group|call|missed|notification|usage|screen ?time|how long|how much|kitna|kitni|kisne|kiska|kiski|aaya|aayi|आया|आई|कितना|कितनी|मैसेज|कॉल|ग्रुप|चैट|समय)',
    caseSensitive: false,
  );

  static bool looksRelevant(String t) => settings.sharePhoneData && _rel.hasMatch(t);

  static Future<String> sync({bool force = false}) async {
    if (!Native.ok) return 'Phone sync is only available in the Android app.';
    if (!settings.sharePhoneData) return 'Sharing is turned off.';
    if (!force &&
        _last != null &&
        DateTime.now().difference(_last!) < const Duration(seconds: 45)) {
      return 'Recently synced.';
    }
    _last = DateTime.now();
    try {
      final st = await Native.status();
      final today = st['usage'] == true ? await Native.usage(1) : [];
      final week = st['usage'] == true ? await Native.usage(7) : [];
      final notes = st['notifications'] == true ? await Native.notifications() : [];
      final calls = await Permission.phone.isGranted ? await Native.callLog(40) : [];
      final contacts = await DeviceService.contactList();
      final r = await http
          .post(
            apiUri('/sync/phone'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'usage_today': today,
              'usage_week': week,
              'notifications': notes,
              'calls': calls,
              'contacts': contacts,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (r.statusCode != 200) {
        return 'Server rejected the sync (${r.statusCode}). Check the access token.';
      }
      return 'Synced: ${today.length} apps, ${notes.length} messages, ${calls.length} calls.';
    } catch (e) {
      return 'Sync failed: $e';
    }
  }
}
