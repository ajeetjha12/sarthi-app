import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

class SessionInfo {
  final String id;
  final String title;
  final String preview;
  final DateTime? ts;
  SessionInfo(this.id, this.title, this.preview, this.ts);
}

class HistoryApi {
  static const _t = Duration(seconds: 8);

  static Future<bool> health() async {
    try {
      final r = await http.get(apiUri('/sessions')).timeout(_t);
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  static Future<List<SessionInfo>> sessions() async {
    final r = await http.get(apiUri('/sessions')).timeout(_t);
    final list = jsonDecode(utf8.decode(r.bodyBytes)) as List;
    return [
      for (final e in list)
        SessionInfo(
          e['session_id'].toString(),
          (e['title'] ?? 'Chat').toString(),
          (e['preview'] ?? '').toString(),
          DateTime.tryParse((e['ts'] ?? '').toString())?.toLocal(),
        )
    ];
  }

  static Future<List<Map<String, dynamic>>> messages(String id) async {
    final r = await http.get(apiUri('/sessions/$id')).timeout(_t);
    final list = jsonDecode(utf8.decode(r.bodyBytes)) as List;
    return [for (final e in list) Map<String, dynamic>.from(e as Map)];
  }

  static Future<void> delete(String id) async {
    await http.delete(apiUri('/sessions/$id')).timeout(_t);
  }

  static Future<void> clearAll() async {
    await http.delete(apiUri('/sessions')).timeout(_t);
  }
}
