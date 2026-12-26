import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

class AiOrb extends StatefulWidget {
  final double size;
  const AiOrb({super.key, this.size = 190});

  @override
  State<AiOrb> createState() => _AiOrbState();
}

class _AiOrbState extends State<AiOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 10))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 1.45,
      height: s * 1.45,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final pulse = 1 + 0.035 * math.sin(2 * math.pi * t * 2);
          return Transform.scale(
            scale: pulse,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // soft outer glow
                Container(
                  width: s * 1.45,
                  height: s * 1.45,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        SC.purple.op(.30),
                        SC.cyan.op(.10),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
                // rotating colour body
                Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      transform: GradientRotation(2 * math.pi * t),
                      colors: const [
                        SC.blue,
                        SC.purple,
                        SC.pink,
                        SC.purple,
                        SC.cyan,
                        SC.blue,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                          color: SC.purple.op(.55),
                          blurRadius: 70,
                          spreadRadius: 6),
                      BoxShadow(
                          color: SC.cyan.op(.30),
                          blurRadius: 110,
                          spreadRadius: 2),
                    ],
                  ),
                ),
                // 3D highlight + rim shading
                Container(
                  width: s,
                  height: s,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      center: const Alignment(-.35, -.45),
                      radius: .95,
                      colors: [
                        Colors.white.op(.55),
                        Colors.white.op(0),
                        SC.bgDeep.op(.55),
                      ],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
