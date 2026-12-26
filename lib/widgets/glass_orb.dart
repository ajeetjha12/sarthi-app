import 'dart:math' as math;

import 'package:flutter/material.dart';

Color _a(Color c, double o) => c.withAlpha((o.clamp(0.0, 1.0) * 255).round());

/// Sarthi glass orb: pulsing sphere, flowing swirl, rotating pink/blue rim.
/// energy 0..1 = how "alive" it is (voice level).
class GlassOrb extends StatefulWidget {
  final double size;
  final double energy;
  const GlassOrb({super.key, this.size = 260, this.energy = 0.0});

  @override
  State<GlassOrb> createState() => _GlassOrbState();
}

class _GlassOrbState extends State<GlassOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, __) => CustomPaint(
          painter: _GlassPainter(_c.value * 600, widget.energy),
        ),
      ),
    );
  }
}

class _GlassPainter extends CustomPainter {
  final double t;
  final double energy;
  _GlassPainter(this.t, this.energy);

  static const _pink = Color(0xFFFF4AA8);
  static const _orange = Color(0xFFFF9A4A);
  static const _cream = Color(0xFFFFE8D6);
  static const _blue = Color(0xFF6B8BFF);
  static const _violet = Color(0xFFB84AFF);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final s = size.width / 360;
    final pulse = 1 + math.sin(t * 1.6) * 0.025 + energy * math.sin(t * 9) * 0.03;
    final r = 108 * s * pulse;

    // outer glow
    canvas.drawCircle(
      c,
      r * 2.1,
      Paint()
        ..shader = RadialGradient(
          colors: [_a(_pink, 0.28 + energy * 0.25), _a(_pink, 0.28 + energy * 0.25), _a(_pink, 0)],
          stops: const [0.0, 0.43, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r * 2.1)),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: r)));

    // dark glass core
    canvas.drawRect(
      Rect.fromCircle(center: c, radius: r),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.22),
          colors: [Color(0xFF2A1747), Color(0xFF0E0820)],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    // swirl streaks
    final a = t * 0.9;
    for (var k = 0; k < 3; k++) {
      final ph = a + k * 2.1;
      final amp = (26 + energy * 34) * (1 - k * 0.22) * s;
      final op = k == 0 ? 0.95 : 0.55;
      final path = Path();
      for (var i = 0; i <= 40; i++) {
        final u = i / 40;
        final x = c.dx - r * 0.82 + u * r * 1.64;
        final y = c.dy +
            math.sin(u * 5.2 + ph) * amp * math.sin(u * math.pi) +
            math.sin(ph * 0.7 + k) * 6 * s;
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (15 - k * 3.5) * s
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 11 * s)
          ..shader = LinearGradient(colors: [_a(_pink, op), _a(_orange, op), _a(_cream, op)])
              .createShader(Rect.fromLTWH(c.dx - r, c.dy - r, r * 2, r * 2)),
      );
    }

    // glass highlight
    final hc = c + Offset(-42 * s, -58 * s);
    canvas.drawCircle(
      hc,
      52 * s,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0x8CD6E0FF),
          const Color(0x00D6E0FF),
        ]).createShader(Rect.fromCircle(center: hc, radius: 52 * s)),
    );
    canvas.restore();

    // rotating rim
    final rimRect = Rect.fromCircle(center: c, radius: r);
    final sweep = SweepGradient(
      transform: GradientRotation(t * 0.5),
      colors: const [_pink, _orange, _blue, _violet, _pink],
    ).createShader(rimRect);
    canvas.drawCircle(
      c,
      r - 2 * s,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (9 + energy * 5) * s
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * s)
        ..shader = sweep,
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5 * s
        ..shader = sweep,
    );

    // voice ripples
    if (energy > 0.05) {
      for (var i = 0; i < 2; i++) {
        final p = (t * 0.8 + i * 0.5) % 1.0;
        canvas.drawCircle(
          c,
          r + (8 + p * 60) * s,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * s
            ..color = _a(const Color(0xFFFF96D2), 0.35 * (1 - p) * energy),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GlassPainter old) => old.t != t || old.energy != energy;
}
