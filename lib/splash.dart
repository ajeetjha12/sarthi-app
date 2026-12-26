import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'widgets/glass_orb.dart';

/// Opening screen: the glass orb fades in and pulses, then Home opens.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _in =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, __, ___) => const HomeScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));
    });
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final size = (w * 0.7).clamp(200.0, 340.0);
    return Scaffold(
      backgroundColor: const Color(0xFF05040B),
      body: Stack(children: [
        Center(
        child: AnimatedBuilder(
          animation: _in,
          builder: (_, __) {
            final v = Curves.easeOutCubic.transform(_in.value);
            return Opacity(
              opacity: v,
              child: Transform.scale(
                scale: 0.8 + 0.2 * v,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlassOrb(size: size, energy: 0.5 * (1 - v) + 0.12),
                    const SizedBox(height: 18),
                    const Text(
                      'Sarthi',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Your voice assistant',
                      style: TextStyle(color: Color(0x99FFFFFF), fontSize: 14),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 36,
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _in, curve: const Interval(0.5, 1.0)),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Made with \u2665 by',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0x80FFFFFF), fontSize: 12, letterSpacing: 1),
                ),
                SizedBox(height: 2),
                Text(
                  'Ajeet Kumar',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xE6FFFFFF),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
