import 'dart:async';

import 'package:flutter/foundation.dart';

import '../device/native_bridge.dart';
import '../settings/app_settings.dart';
import 'speech_in.dart';
import 'speech_out.dart';

class VoiceController extends ChangeNotifier {
  final SpeechIn _in = SpeechIn();
  final SpeechOut out = SpeechOut();
  final void Function(String text) onText;
  final bool Function() isBusy;

  bool listening = false; // command sun rahi hai
  bool wakeActive = false; // waiting for "Sarthi"
  bool inSession = false; // conversation open until the user says "out"
  bool manualSession = false; // opened from the voice screen
  String partial = '';

  bool _disposed = false;
  bool _wakeRunning = false;

  bool get speaking => out.busy;

  static const _wakes = [
    'sarthi', 'saarthi', 'sarathi', 'sarthy', 'sarathy',
    'सारथी', 'सारथि', 'सार्थी', 'सार्थि', 'सारती', 'सरथी', 'sarthee', 'saarti', 'sarti',
  ];

  static const _exits = {
    'out', 'bye', 'goodbye', 'stop', 'stop listening', 'that is all', 'thats all', 'over',
    'band karo', 'bas karo', 'bas', 'ok bye',
    'आउट', 'बाय', 'बंद करो', 'बस करो', 'बस', 'रुक जाओ', 'ओवर', 'बंद',
  };

  VoiceController({required this.onText, required this.isBusy}) {
    out.onChange = _n;
    out.init();
    settings.addListener(_syncWake);
    _syncWake();
  }

  void _n() {
    if (!_disposed) notifyListeners();
  }

  void toggleSound() {
    settings.update(() => settings.soundOn = !settings.soundOn);
    if (!settings.soundOn) out.stop();
  }

  Future<void> stopSpeaking() => out.stop();

  bool _hasWake(String t) {
    final l = t.toLowerCase();
    return _wakes.any((w) => l.contains(w));
  }

  String _afterWake(String t) {
    final l = t.toLowerCase();
    var best = -1;
    var len = 0;
    for (final w in _wakes) {
      final i = l.indexOf(w);
      if (i != -1 && (best == -1 || i < best)) {
        best = i;
        len = w.length;
      }
    }
    if (best == -1) return t;
    return t.substring(best + len).replaceFirst(RegExp(r'^[\s,.!?:\-।]+'), '').trim();
  }

  void _syncWake() {
    if (settings.wakeWord && !_wakeRunning) {
      _wakeLoop();
    } else if (!settings.wakeWord && _wakeRunning) {
      _wakeRunning = false;
      _in.stop();
    }
  }

  Future<void> _wakeLoop() async {
    _wakeRunning = true;
    wakeActive = true;
    _n();
    while (_wakeRunning && !_disposed) {
      if (listening || inSession || isBusy() || out.busy) {
        await Future.delayed(const Duration(milliseconds: 600));
        continue;
      }
      final sw = Stopwatch()..start();
      final done = Completer<void>();
      String? hit;
      final ok = await _in.start(
        locale: settings.sttLocale,
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 60),
        onPartial: (p) {
          if (hit == null && _hasWake(p)) {
            hit = p;
            _in.stop();
          }
        },
        onFinal: (t) {
          if (_hasWake(t)) hit = t;
          if (!done.isCompleted) done.complete();
        },
        onEnd: () {
          if (!done.isCompleted) done.complete();
        },
      );
      if (!ok) {
        _wakeRunning = false;
        break;
      }
      await done.future;
      if (hit != null) await _onWake(hit!);
      await Future.delayed(Duration(milliseconds: sw.elapsedMilliseconds < 700 ? 1200 : 250));
    }
    wakeActive = false;
    _wakeRunning = false;
    _n();
  }

  /// Voice screen: keep listening command after command until closed.
  Future<void> startManualSession() async {
    if (inSession) return;
    manualSession = true;
    await _runSession('');
    manualSession = false;
  }

  Future<void> stopSession() async {
    inSession = false;
    manualSession = false;
    await _in.stop();
    await out.stop();
  }

  bool _isExit(String t) {
    var l = t.toLowerCase().replaceAll(RegExp(r"[.!?।,']"), ' ');
    for (final w in _wakes) {
      l = l.replaceAll(w, ' ');
    }
    l = l.replaceAll(RegExp(r'\b(?:ok|okay|hey|hi)\b'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return _exits.contains(l);
  }

  Future<void> _onWake(String text) async {
    Native.open('bringToFront'); // like Siri: bring Sarthi up when she hears her name
    final cmd = _afterWake(text);
    if (cmd.length < 3) {
      out.enqueue(settings.lang == 'en' ? 'Hmm?' : 'हम्म?');
      for (var i = 0; i < 12 && out.busy; i++) {
        await Future.delayed(const Duration(milliseconds: 250));
      }
      await _runSession('');
    } else {
      await _runSession(cmd);
    }
  }

  /// Alexa / Gemini style: after "Sarthi" the mic stays on, command after command,
  /// until the user says "out" (or "bye", "bas karo", ...).
  Future<void> _runSession(String first) async {
    inSession = true;
    _n();
    var cmd = first;
    var lastActive = DateTime.now();
    try {
      while (inSession && !_disposed && (_wakeRunning || manualSession)) {
        if (cmd.isNotEmpty) {
          if (_isExit(cmd)) {
            out.enqueue(settings.lang == 'en' ? 'Okay, bye!' : 'ठीक है, बाय!');
            break;
          }
          lastActive = DateTime.now();
          onText(cmd);
          cmd = '';
          await Future.delayed(const Duration(milliseconds: 400));
          for (var i = 0; i < 240 && (isBusy() || out.busy); i++) {
            await Future.delayed(const Duration(milliseconds: 250));
          }
          await Future.delayed(const Duration(milliseconds: 400));
          continue;
        }
        if (DateTime.now().difference(lastActive) > const Duration(minutes: 30)) break;
        final sw = Stopwatch()..start();
        final done = Completer<String>();
        listening = true;
        partial = '';
        _n();
        final ok = await _in.start(
          locale: settings.sttLocale,
          pauseFor: const Duration(milliseconds: 2500),
          listenFor: const Duration(seconds: 120),
          onPartial: (p) {
            partial = p;
            _n();
          },
          onFinal: (t) {
            if (!done.isCompleted) done.complete(t);
          },
          onEnd: () {
            if (!done.isCompleted) done.complete('');
          },
        );
        if (!ok) break;
        cmd = (await done.future).trim();
        listening = false;
        partial = '';
        _n();
        if (cmd.isEmpty && sw.elapsedMilliseconds < 700) {
          await Future.delayed(const Duration(milliseconds: 800));
        }
      }
    } finally {
      inSession = false;
      listening = false;
      partial = '';
      _n();
    }
  }

  /// Jawab bolne ke baad apne aap dobara sunna (dost ki tarah baat chalti rahe).
  Future<void> followUp() async {
    if (inSession || !settings.conversationMode || !settings.soundOn || listening || _disposed) return;
    for (var i = 0; i < 160 && out.busy; i++) {
      await Future.delayed(const Duration(milliseconds: 250));
    }
    await Future.delayed(const Duration(milliseconds: 500));
    if (!listening && !_disposed && !isBusy()) {
      await toggle(listenFor: const Duration(seconds: 8));
    }
  }

  /// Mic button: tap to start, tap again to send.
  Future<void> toggle({Duration listenFor = const Duration(seconds: 30)}) async {
    if (listening) {
      await _in.stop();
      return;
    }
    await out.stop();
    await _in.stop();
    await Future.delayed(const Duration(milliseconds: 200));
    listening = true;
    partial = '';
    _n();

    final ok = await _in.start(
      locale: settings.sttLocale,
      listenFor: listenFor,
      onPartial: (p) {
        partial = p;
        _n();
      },
      onFinal: (t) {
        listening = false;
        partial = '';
        _n();
        onText(t);
      },
      onEnd: () {
        listening = false;
        partial = '';
        _n();
      },
    );
    if (!ok) {
      listening = false;
      _n();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _wakeRunning = false;
    settings.removeListener(_syncWake);
    out.dispose();
    super.dispose();
  }
}
