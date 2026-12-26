import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config.dart';

class MemoryApi {
  static const _t = Duration(seconds: 8);
  static const _json = {'Content-Type': 'application/json'};

  static Future<Map<String, dynamic>> all() async {
    final r = await http.get(apiUri('/memory')).timeout(_t);
    return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
  }

  static Future<void> add(String text) async {
    await http
        .post(apiUri('/memory'), headers: _json, body: jsonEncode({'text': text}))
        .timeout(_t);
  }

  static Future<void> deleteFact(String id) async {
    await http.delete(apiUri('/memory/$id')).timeout(_t);
  }

  static Future<void> deleteSkill(String name) async {
    await http
        .delete(apiUri('/skills/${Uri.encodeComponent(name)}'))
        .timeout(_t);
  }

  static Future<void> feedback({
    required String rating,
    required String question,
    required String answer,
    String note = '',
  }) async {
    await http
        .post(
          apiUri('/feedback'),
          headers: _json,
          body: jsonEncode({
            'rating': rating,
            'question': question,
            'answer': answer,
            'note': note,
          }),
        )
        .timeout(_t);
  }
}
