import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../config.dart';

class Attachment {
  final String name;
  final String kind; // image | text
  final String text; // image description or file text
  Attachment(this.name, this.kind, this.text);
}

class MediaApi {
  static Future<Attachment> upload(Uint8List bytes, String name) async {
    final req = http.MultipartRequest('POST', apiUri('/upload'));
    req.files.add(http.MultipartFile.fromBytes('file', bytes, filename: name));
    final streamed = await req.send().timeout(const Duration(seconds: 60));
    final r = await http.Response.fromStream(streamed);
    if (r.statusCode != 200) throw Exception('server said ${r.statusCode}');
    final d = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
    return Attachment(name, d['kind'].toString(), d['text'].toString());
  }

  static Future<Uint8List> generateImage({
    required String prompt,
    String style = '',
    String ratio = '1:1',
    String model = 'flux',
  }) async {
    final r = await http
        .get(apiUri('/image/generate', {
          'prompt': prompt,
          'style': style,
          'ratio': ratio,
          'model': model,
        }))
        .timeout(const Duration(seconds: 120));
    if (r.statusCode != 200 || !(r.headers['content-type'] ?? '').startsWith('image')) {
      throw Exception('image service error ${r.statusCode}');
    }
    return r.bodyBytes;
  }
}
