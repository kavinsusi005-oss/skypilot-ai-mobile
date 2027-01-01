import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';
import '../widgets/hud_orb.dart';
import 'home_shell.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1600), _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    final ctrl = context.read<AppController>();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ctrl.onboardingDone ? const HomeShell() : const OnboardingScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 0.9,
            colors: [Color(0xFF022638), SkyColors.bg],
          ),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            HudOrb(state: 'THINKING', size: 190),
            SizedBox(height: 24),
            Text(
              'SKYPILOT AI',
              style: TextStyle(
                color: SkyColors.cyan,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: 3.5,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'MOBILE AGENT ECOSYSTEM',
              style: TextStyle(
                color: SkyColors.textMuted,
                fontSize: 11,
                letterSpacing: 2.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
