import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Animated particle sphere (orange -> pink -> purple -> blue) that "breathes" with voice energy.
class ParticleOrb extends StatefulWidget {
  final double size;
  final double energy; // 0..1
  const ParticleOrb({super.key, this.size = 250, this.energy = 0.1});

  @override
  State<ParticleOrb> createState() => _ParticleOrbState();
}

class _ParticleOrbState extends State<ParticleOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();
  late final List<List<double>> _pts = _make(1100);

  static List<List<double>> _make(int n) {
    final out = <List<double>>[];
    final ga = math.pi * (3 - math.sqrt(5));
    for (var i = 0; i < n; i++) {
      final y = 1 - (i / (n - 1)) * 2;
      final r = math.sqrt(1 - y * y);
      final th = ga * i;
      out.add([math.cos(th) * r, y, math.sin(th) * r]);
    }
    return out;
  }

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
        builder: (context, _) => CustomPaint(
          painter: _OrbPainter(_pts, _c.value * 30, widget.energy),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  final List<List<double>> pts;
  final double t;
  final double energy;
  _OrbPainter(this.pts, this.t, this.energy);

  static const _stops = [Color(0xFFFFB347), Color(0xFFFF5E8A), Color(0xFFB04CFF), Color(0xFF4C6BFF)];

  Color _col(double y) {
    final v = (1 - y) / 2 * (_stops.length - 1);
    final i = math.min(math.max(v.floor(), 0), _stops.length - 2);
    return Color.lerp(_stops[i], _stops[i + 1], v - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final rad = size.width * 0.36;
    canvas.drawCircle(
      c,
      rad * 1.3,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0x33B04CFF), Colors.transparent])
            .createShader(Rect.fromCircle(center: c, radius: rad * 1.5)),
    );
    final rot = t * 0.35;
    final cr = math.cos(rot), sr = math.sin(rot);
    final amp = 0.10 + 0.18 * energy;
    final paint = Paint();
    for (final p in pts) {
      final lat = math.asin(p[1]);
      final lon = math.atan2(p[2], p[0]);
      final d = 1 +
          amp * math.sin(lon * 3 + t * 1.6) * math.cos(lat * 4 - t * 1.1) +
          amp * 0.5 * math.sin(lat * 7 + t * 2.3);
      final x = p[0] * d, y = p[1] * d, z = p[2] * d;
      final xr = x * cr + z * sr;
      final zr = -x * sr + z * cr;
      final depth = ((zr + 1.4) / 2.8).clamp(0.0, 1.0);
      var a = (60 + 195 * depth).round();
      if (a > 255) a = 255;
      paint.color = _col(p[1]).withAlpha(a);
      canvas.drawCircle(Offset(c.dx + xr * rad, c.dy + y * rad), 0.7 + 1.4 * depth, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbPainter old) => true;
}
