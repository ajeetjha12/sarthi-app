import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../chat/chat_controller.dart';
import '../theme.dart';
import '../voice/voice_controller.dart';

/// Full-screen voice mode: animated waveform, timer, keeps listening until closed.
class VoiceScreen extends StatefulWidget {
  final VoiceController voice;
  final ChatController chat;
  const VoiceScreen({super.key, required this.voice, required this.chat});

  @override
  State<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends State<VoiceScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _wave =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  Timer? _tick;
  int _secs = 0;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _secs++);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.voice.startManualSession());
  }

  @override
  void dispose() {
    _tick?.cancel();
    _wave.dispose();
    widget.voice.stopSession();
    super.dispose();
  }

  String get _time =>
      '${(_secs ~/ 60).toString().padLeft(2, '0')}:${(_secs % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.black, Colors.black, Color(0xFF3B0A5E), Color(0xFFB0145A), Color(0xFFFF3B30)],
                  stops: [0.0, 0.45, 0.68, 0.87, 1.0],
                ),
              ),
            ),
          ),
          SafeArea(
            child: AnimatedBuilder(
              animation: Listenable.merge([_wave, widget.voice, widget.chat]),
              builder: (context, _) {
                final v = widget.voice;
                final energy = v.speaking ? 0.9 : (v.listening ? 0.35 + math.min(v.partial.length, 30) / 60 : 0.12);
                final msgs = widget.chat.messages;
                String you = '', her = '';
                for (final m in msgs.reversed) {
                  if (m.isUser && you.isEmpty) you = m.text;
                  if (!m.isUser && her.isEmpty && m.text.isNotEmpty) her = m.text;
                  if (you.isNotEmpty && her.isNotEmpty) break;
                }
                final shown = v.listening && v.partial.isNotEmpty ? v.partial : (v.speaking || widget.chat.busy ? her : (v.listening ? 'Listening…' : her));
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      child: Row(children: [
                        _btn(Icons.arrow_back_rounded, () => Navigator.of(context).pop()),
                        const Spacer(),
                        _btn(Icons.more_vert_rounded, () {}),
                      ]),
                    ),
                    const Spacer(flex: 2),
                    SizedBox(
                      height: 200,
                      width: double.infinity,
                      child: CustomPaint(painter: _WavePainter(_wave.value * 2 * math.pi, energy)),
                    ),
                    const SizedBox(height: 8),
                    Text(_time, style: const TextStyle(color: Colors.white70, fontSize: 20)),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Text(
                        shown,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.4),
                      ),
                    ),
                    const Spacer(flex: 3),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _ring(Icons.pause_rounded, () => v.stopSpeaking()),
                          GestureDetector(
                            onTap: () => v.stopSpeaking(),
                            child: Container(
                              width: 78,
                              height: 78,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFB04CFF), Color(0xFFFF4DA6)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                      color: const Color(0xFFFF4DA6).op(.5 + .3 * energy),
                                      blurRadius: 30 + 30 * energy,
                                      spreadRadius: 2 + 8 * energy),
                                ],
                              ),
                              child: const Icon(Icons.mic_rounded, color: Colors.white, size: 34),
                            ),
                          ),
                          _ring(Icons.close_rounded, () => Navigator.of(context).pop()),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _btn(IconData i, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          width: 46,
          height: 46,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF17171C)),
          child: Icon(i, color: Colors.white),
        ),
      );

  Widget _ring(IconData i, VoidCallback f) => GestureDetector(
        onTap: f,
        child: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.op(.7), width: 1.5),
          ),
          child: Icon(i, color: Colors.white),
        ),
      );
}

class _WavePainter extends CustomPainter {
  final double t;
  final double energy;
  _WavePainter(this.t, this.energy);

  @override
  void paint(Canvas canvas, Size s) {
    final mid = s.height / 2;
    final shader = const LinearGradient(
      colors: [Color(0xFF4FC3F7), Color(0xFFB04CFF), Color(0xFFFF4DA6)],
    ).createShader(Rect.fromLTWH(0, 0, s.width, s.height));
    for (var k = 0; k < 7; k++) {
      final path = Path();
      for (var x = 0.0; x <= s.width; x += 4) {
        final nx = x / s.width;
        final env = math.sin(nx * math.pi);
        final y = mid +
            math.sin(nx * (3 + k) * math.pi * 0.7 + t * (1 + k * 0.3) + k) *
                env *
                (12 + energy * 70) *
                (1 - k * 0.09);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..shader = shader,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) => true;
}
