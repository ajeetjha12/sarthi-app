import 'package:flutter/material.dart';

class SC {
  static const bg = Color(0xFF0A0F1D);
  static const bgDeep = Color(0xFF070A14);
  static const cyan = Color(0xFF22D3EE);
  static const purple = Color(0xFF8B5CF6);
  static const pink = Color(0xFFEC4899);
  static const blue = Color(0xFF3B82F6);
  static const text = Color(0xFFE8ECF8);
  static const muted = Color(0xFF8A94AD);
  static const gradient = LinearGradient(
    colors: [cyan, purple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

extension ColorOp on Color {
  /// Opacity helper (0.0 - 1.0) that works on every Flutter version.
  Color op(double o) => withAlpha((o * 255).round());
}

ThemeData sarthiTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: SC.bg,
      colorScheme: const ColorScheme.dark(
        primary: SC.cyan,
        secondary: SC.purple,
        surface: SC.bg,
      ),
    );
