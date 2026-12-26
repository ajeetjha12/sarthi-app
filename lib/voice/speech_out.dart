import 'dart:async';
import 'dart:collection';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../settings/app_settings.dart';

/// Natural Indian neural voice from the Sarthi backend (/tts).
/// Har vakya ka audio pehle se mangwa liya jata hai (prefetch), isliye
/// vakyon ke beech gap nahi aata.
class SpeechOut {
  final AudioPlayer _player = AudioPlayer();
  final Queue<String> _q = Queue();
  bool _playing = false;
  Timer? _watchdog;

  /// Jab bhi bolna shuru/band ho, UI ko batane ke liye.
  VoidCallback? onChange;

  bool get busy => _playing || _q.isNotEmpty;

  Future<void> init() async {
    _player.onPlayerComplete.listen((_) {
      _watchdog?.cancel();
      _playing = false;
      onChange?.call();
      _pump();
    });
  }

  String _url(String text) {
    final pct = ((settings.speechRate - 0.5) * 100).round();
    return apiUri('/tts', {
      'text': text,
      'lang': settings.lang,
      'voice': settings.voiceGender,
      'rate': '$pct',
    }).toString();
  }

  void enqueue(String text) {
    if (!settings.soundOn) return;
    final url = _url(text);
    // prefetch: server audio bana ke cache kar leta hai
    http.get(Uri.parse(url)).then((_) {}, onError: (_) {});
    _q.add(url);
    _pump();
  }

  Future<void> _pump() async {
    if (_playing || _q.isEmpty) return;
    _playing = true;
    onChange?.call();
    final url = _q.removeFirst();
    _watchdog?.cancel();
    _watchdog = Timer(const Duration(seconds: 40), () {
      _playing = false;
      onChange?.call();
      _pump();
    });
    try {
      await _player.play(UrlSource(url));
    } catch (_) {
      _watchdog?.cancel();
      _playing = false;
      onChange?.call();
      _pump();
    }
  }

  Future<void> stop() async {
    _q.clear();
    _watchdog?.cancel();
    _playing = false;
    try {
      await _player.stop();
    } catch (_) {}
    onChange?.call();
  }

  /// Settings ke "Test voice" button ke liye.
  Future<String> test() async {
    await stop();
    final sample = switch (settings.lang) {
      'en' => "Hi! I'm Sarthi, your friend. Tell me, what's up today?",
      'hi' => 'हाय! मैं सारथी हूँ, तुम्हारी दोस्त। बोलो, आज क्या चल रहा है?',
      _ => 'हाय! मैं Sarthi हूँ, तुम्हारी दोस्त। बोलो, आज क्या plan है?',
    };
    try {
      final r = await http.get(Uri.parse(_url(sample))).timeout(const Duration(seconds: 25));
      if (r.statusCode != 200) {
        return 'Server voice error ${r.statusCode}. Backend mein "pip install -U edge-tts" chalao aur internet check karo.';
      }
    } catch (e) {
      return 'Backend se voice nahi mili. Server chal raha hai? ($e)';
    }
    final wasOn = settings.soundOn;
    if (!wasOn) return 'Voice theek hai, par Sound band hai. Settings mein on karo.';
    enqueue(sample);
    return 'Voice OK (${settings.lang}, ${settings.voiceGender})';
  }

  void dispose() {
    stop();
    _player.dispose();
  }
}
