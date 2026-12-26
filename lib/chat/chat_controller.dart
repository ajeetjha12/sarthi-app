import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'dart:typed_data';

import '../api/history_api.dart';
import '../api/media_api.dart';
import '../config.dart';
import '../settings/app_settings.dart';
import '../voice/speech_out.dart';

class ToolStep {
  final String tool;
  final String input;
  String? output;
  bool done = false;
  ToolStep(this.tool, this.input);
}

class ChatMessage {
  final bool isUser;
  String text;
  final List<ToolStep> steps = [];
  bool streaming;
  String question = '';
  int rating = 0; // 1 up, -1 down
  Uint8List? image;
  bool generating = false;
  List<String> attachments = [];
  ChatMessage({required this.isUser, this.text = '', this.streaming = false});
}

class ChatController extends ChangeNotifier {
  final List<ChatMessage> messages = [];
  String? sessionId;
  bool busy = false;

  SpeechOut? speaker;
  void Function(Map<String, dynamic> action)? onAction;
  void Function()? onVoiceReplyDone;
  Future<String?> Function(String text)? fastIntent;
  Future<void> Function(String text)? beforeSend;

  WebSocketChannel? _ch;
  StreamSubscription? _sub;

  final RegExp _enders = RegExp(r'[।.!?\n]');
  String _buf = '';
  int _spoken = 0;

  static String _fmt(dynamic input) {
    if (input is Map) return input.values.join(', ');
    return input?.toString() ?? '';
  }

  void _speak(String s, bool voice) {
    if (speaker == null) return;
    final cleaned = s.replaceAll(RegExp(r'[*#`_>\[\]]'), '').trim();
    if (cleaned.length < 2) return;
    // typed (long) answers: sirf shuruaati hissa bolo
    if (!voice && _spoken > 500) return;
    _spoken += cleaned.length;
    speaker!.enqueue(cleaned);
  }

  bool _spokeFirst = false;

  void _feedSpeech(String tok, bool voice) {
    _buf += tok;
    while (true) {
      var idx = _buf.indexOf(_enders);
      if (!_spokeFirst) {
        // start talking earlier: first chunk may end at a comma
        final c = _buf.indexOf(RegExp(r'[,،]'));
        if (c >= 20 && (idx == -1 || c < idx)) idx = c;
      }
      if (idx == -1) break;
      final sentence = _buf.substring(0, idx + 1);
      _buf = _buf.substring(idx + 1);
      _spokeFirst = true;
      _speak(sentence, voice);
    }
  }

  void _flushSpeech(bool voice) {
    if (_buf.trim().isNotEmpty) _speak(_buf, voice);
    _buf = '';
  }

  Future<void> send(String text, {bool voice = false}) async {
    final t = text.trim();
    if (t.isEmpty || busy) return;
    final quick = await fastIntent?.call(t);
    if (quick != null) {
      messages.add(ChatMessage(isUser: true, text: t));
      messages.add(ChatMessage(isUser: false, text: quick));
      if (voice && settings.soundOn) speaker?.enqueue(quick);
      notifyListeners();
      return;
    }
    busy = true;
    await speaker?.stop();
    _buf = '';
    _spoken = 0;
    _spokeFirst = false;
    final speakOn = settings.soundOn && (voice || settings.speakTyped);
    final attNames = pending.map((a) => a.name).toList();
    final wire = _compose(t);
    messages.add(ChatMessage(isUser: true, text: t)..attachments = attNames);
    final reply = ChatMessage(isUser: false, streaming: true)..question = t;
    messages.add(reply);
    notifyListeners();

    try {
      await beforeSend?.call(t);
      final ch = WebSocketChannel.connect(Uri.parse(wsUrl));
      _ch = ch;
      await ch.ready;
      ch.sink.add(jsonEncode({
        'type': 'prompt',
        'session_id': sessionId,
        'content': wire,
        'mode': voice ? 'voice' : 'text',
        'lang': settings.lang,
        'name': settings.userName,
        'learn': settings.learning,
      }));

      final finished = Completer<void>();
      void finish() {
        if (!finished.isCompleted) finished.complete();
      }

      _sub = ch.stream.listen(
        (raw) {
          final ev = jsonDecode(raw as String) as Map<String, dynamic>;
          switch (ev['type']) {
            case 'start':
              sessionId = ev['session_id'] as String?;
              break;
            case 'token':
              final tok = (ev['content'] ?? '').toString();
              reply.text += tok;
              if (speakOn) _feedSpeech(tok, voice);
              break;
            case 'tool_start':
              reply.steps.add(ToolStep(ev['tool'].toString(), _fmt(ev['input'])));
              break;
            case 'tool_end':
              for (var i = reply.steps.length - 1; i >= 0; i--) {
                final s = reply.steps[i];
                if (s.tool == ev['tool'] && !s.done) {
                  s.done = true;
                  s.output = ev['output']?.toString();
                  break;
                }
              }
              break;
            case 'action':
              onAction?.call(ev);
              break;
            case 'error':
              reply.text += '\n⚠️ ${ev['message']}';
              finish();
              break;
            case 'done':
              finish();
              break;
          }
          notifyListeners();
        },
        onError: (e) {
          reply.text += '\n⚠️ Connection error: $e';
          finish();
        },
        onDone: finish,
      );
      await finished.future;
    } catch (e) {
      reply.text = 'Backend se connect nahi ho paya. Kya server chal raha hai? ($e)';
    } finally {
      if (speakOn) _flushSpeech(voice);
      reply.streaming = false;
      busy = false;
      await _sub?.cancel();
      await _ch?.sink.close();
      notifyListeners();
      if (voice && settings.soundOn) onVoiceReplyDone?.call();
    }
  }

  // ---------- attachments (photos / files) ----------
  final List<Attachment> pending = [];
  int uploading = 0;

  /// Returns an error message, or null on success.
  Future<String?> attachFile(Uint8List bytes, String name) async {
    uploading++;
    notifyListeners();
    try {
      pending.add(await MediaApi.upload(bytes, name));
      return null;
    } catch (e) {
      return 'Could not upload $name: $e';
    } finally {
      uploading--;
      notifyListeners();
    }
  }

  void removePending(int i) {
    if (i >= 0 && i < pending.length) {
      pending.removeAt(i);
      notifyListeners();
    }
  }

  String _compose(String t) {
    if (pending.isEmpty) return t;
    final b = StringBuffer();
    for (final a in pending) {
      b.writeln('[Attached ${a.kind == 'image' ? 'image' : 'file'}: ${a.name}]');
      b.writeln(a.kind == 'image' ? 'Image description: ${a.text}' : a.text);
      b.writeln();
    }
    b.write(t);
    pending.clear();
    return b.toString();
  }

  // ---------- image generation ----------
  Future<void> generateImage({
    required String prompt,
    String style = '',
    String ratio = '1:1',
    String model = 'flux',
    Uint8List? reference,
    String? referenceName,
    bool addUser = true,
  }) async {
    if (addUser) {
      messages.add(ChatMessage(isUser: true, text: prompt)
        ..attachments = [if (referenceName != null) referenceName]);
    }
    final r = ChatMessage(isUser: false)..generating = true;
    messages.add(r);
    notifyListeners();
    try {
      var p = prompt;
      if (reference != null) {
        final a = await MediaApi.upload(reference, referenceName ?? 'reference.jpg');
        p = '$prompt. Use this reference image: ${a.text}';
      }
      r.image = await MediaApi.generateImage(prompt: p, style: style, ratio: ratio, model: model);
    } catch (e) {
      r.text = 'Could not create the image: $e';
    }
    r.generating = false;
    notifyListeners();
  }

  Future<void> openSession(String id) async {
    await speaker?.stop();
    try {
      final msgs = await HistoryApi.messages(id);
      messages
        ..clear()
        ..addAll([
          for (final m in msgs)
            ChatMessage(
              isUser: m['role'] == 'user',
              text: (m['content'] ?? '').toString(),
            )
        ]);
      sessionId = id;
    } catch (_) {}
    notifyListeners();
  }

  Future<void> reset() async {
    await speaker?.stop();
    await _sub?.cancel();
    await _ch?.sink.close();
    messages.clear();
    sessionId = null;
    busy = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _ch?.sink.close();
    super.dispose();
  }
}
