import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';
import 'home_shell.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pager = PageController();
  int _index = 0;

  static const _slides = [
    (
      icon: Icons.auto_awesome_rounded,
      color: SkyColors.cyan,
      title: 'Multilingual AI Copilot',
      body:
          'Chat and speak naturally in English, Tamil, Hindi, Telugu, Malayalam, Kannada, and more — powered directly by your own API keys (Gemini, OpenRouter, OpenAI, Anthropic, or Ollama).',
    ),
    (
      icon: Icons.devices_other_rounded,
      color: SkyColors.green,
      title: 'Paired With Your Desktop',
      body:
          'Connect securely over WebSockets to your SKYPILOT AI Desktop to trigger computer, browser, and coding workflows while watching live progress from your phone.',
    ),
    (
      icon: Icons.verified_user_rounded,
      color: SkyColors.amber,
      title: 'Zero Hardcoded Secrets',
      body:
          'Credentials stay encrypted inside Android Keystore / iOS Keychain. Risky desktop operations require explicit authorization, with a one-tap Emergency STOP always ready.',
    ),
  ];

  Future<void> _finish() async {
    await context.read<AppController>().completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(onPressed: _finish, child: const Text('Skip')),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _pager,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: s.color.withValues(alpha: 0.14),
                            border: Border.all(color: s.color.withValues(alpha: 0.65), width: 2),
                          ),
                          child: Icon(s.icon, size: 52, color: s.color),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SkyColors.textPrimary,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          s.body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: SkyColors.textMuted,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    height: 6,
                    width: i == _index ? 26 : 8,
                    decoration: BoxDecoration(
                      color: i == _index ? SkyColors.cyan : SkyColors.borderBright,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (isLast) {
                      _finish();
                    } else {
                      _pager.nextPage(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                  child: Text(isLast ? 'Launch SKYPILOT AI' : 'Continue'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
