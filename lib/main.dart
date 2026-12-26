import 'package:flutter/material.dart';

import 'settings/app_settings.dart';
import 'splash.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await settings.load();
  runApp(const SarthiApp());
}

class SarthiApp extends StatelessWidget {
  const SarthiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sarthi',
      debugShowCheckedModeBanner: false,
      theme: sarthiTheme(),
      home: const SplashScreen(),
    );
  }
}
