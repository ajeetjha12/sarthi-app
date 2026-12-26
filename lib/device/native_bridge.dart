import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Talks to the Android-only native code (usage stats, notifications, call log, accessibility).
class Native {
  static const _c = MethodChannel('sarthi/device');

  static bool get ok => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _none = {'usage': false, 'notifications': false, 'accessibility': false};

  static Future<Map<String, bool>> status() async {
    if (!ok) return Map<String, bool>.from(_none);
    try {
      final r = await _c.invokeMapMethod<String, dynamic>('status');
      return {for (final e in (r ?? {}).entries) e.key: e.value == true};
    } catch (_) {
      return Map<String, bool>.from(_none);
    }
  }

  static Future<void> open(String method) async {
    if (!ok) return;
    try {
      await _c.invokeMethod(method);
    } catch (_) {}
  }

  static Future<List<dynamic>> _list(String m, [Map<String, dynamic>? args]) async {
    if (!ok) return [];
    try {
      final s = await _c.invokeMethod<String>(m, args);
      return jsonDecode(s ?? '[]') as List;
    } catch (_) {
      return [];
    }
  }

  static Future<List<dynamic>> usage(int days) => _list('usage', {'days': days});
  static Future<List<dynamic>> notifications() => _list('notifications');
  static Future<List<dynamic>> callLog(int limit) => _list('callLog', {'limit': limit});

  static Future<bool> setAlarm(int h, int m, String label) async {
    if (!ok) return false;
    try {
      await _c.invokeMethod('setAlarm', {'hour': h, 'minute': m, 'label': label});
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> setTimer(int seconds, String label) async {
    if (!ok) return false;
    try {
      await _c.invokeMethod('setTimer', {'seconds': seconds, 'label': label});
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> armSend() async {
    if (!ok) return;
    try {
      await _c.invokeMethod('armSend');
    } catch (_) {}
  }
}
