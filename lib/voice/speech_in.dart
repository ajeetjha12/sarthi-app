import 'package:speech_to_text/speech_to_text.dart';

/// Speech-to-text. start() ke baad bolo; 2 sec chup raho to final text milta hai.
class SpeechIn {
  final SpeechToText _stt = SpeechToText();
  bool _ready = false;
  bool _active = false;
  bool _delivered = false;
  String _last = '';
  DateTime _startedAt = DateTime.fromMillisecondsSinceEpoch(0);
  void Function(String)? _onFinal;
  void Function()? _onEnd;

  Future<bool> start({
    required String locale,
    required void Function(String) onPartial,
    required void Function(String) onFinal,
    required void Function() onEnd,
    Duration pauseFor = const Duration(milliseconds: 2200),
    Duration listenFor = const Duration(seconds: 30),
  }) async {
    if (!_ready) {
      try {
        _ready = await _stt.initialize(
          onStatus: (s) {
            if (DateTime.now().difference(_startedAt).inMilliseconds < 500) return;
            if (s == 'done' || s == 'notListening') _finish();
          },
          onError: (_) => _finish(),
        );
      } catch (_) {
        _ready = false;
      }
    }
    if (!_ready) return false;

    _delivered = false;
    _last = '';
    _onFinal = onFinal;
    _onEnd = onEnd;
    _active = true;
    _startedAt = DateTime.now();

    try {
      await _stt.listen(
        onResult: (r) {
          _last = r.recognizedWords;
          if (r.finalResult) {
            _finish();
          } else {
            onPartial(_last);
          }
        },
        localeId: locale,
        listenFor: listenFor,
        pauseFor: pauseFor,
        listenOptions: SpeechListenOptions(
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (_) {
      _active = false;
      return false;
    }
    return true;
  }

  void _finish() {
    if (!_active || _delivered) return;
    _delivered = true;
    _active = false;
    final t = _last.trim();
    if (t.isNotEmpty) {
      _onFinal?.call(t);
    } else {
      _onEnd?.call();
    }
  }

  Future<void> stop() async {
    try {
      await _stt.stop();
    } catch (_) {}
  }
}
