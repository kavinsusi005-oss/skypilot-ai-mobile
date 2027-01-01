import 'package:flutter/material.dart';

import 'core/theme/skypilot_theme.dart';
import 'screens/splash_screen.dart';

class SkyPilotMobileApp extends StatelessWidget {
  const SkyPilotMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SKYPILOT AI Mobile',
      debugShowCheckedModeBanner: false,
      theme: SkyPilotTheme.dark(),
      home: const SplashScreen(),
    );
  }
}
