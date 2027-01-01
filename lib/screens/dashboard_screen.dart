import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';
import '../widgets/hud_orb.dart';
import '../widgets/status_pill.dart';
import 'browser_agent_screen.dart';
import 'coding_agent_screen.dart';
import 'notifications_screen.dart';
import 'pairing_screen.dart';

class DashboardScreen extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const DashboardScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    final paired = ctrl.desktop.isConnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SKYPILOT AI'),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_none_rounded),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                ),
              ),
              if (ctrl.unreadAlertsCount > 0)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(color: SkyColors.red, shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: Icon(
              Icons.emergency_rounded,
              color: SkyColors.red,
            ),
            tooltip: 'Emergency STOP',
            onPressed: () => ctrl.emergencyStop(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  HudOrb(state: ctrl.orbState, size: 150),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      StatusPill(
                        label: ctrl.providerConfigured
                            ? '${ctrl.provider}:${ctrl.model}'
                            : 'API KEY NEEDED',
                        color: ctrl.providerConfigured ? SkyColors.cyan : SkyColors.amber,
                        icon: Icons.bolt_rounded,
                      ),
                      StatusPill(
                        label: paired ? 'DESKTOP LINKED' : 'MOBILE STANDALONE',
                        color: paired ? SkyColors.green : SkyColors.textMuted,
                        icon: paired ? Icons.link_rounded : Icons.phone_android_rounded,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'AGENTS & TOOLS',
            style: TextStyle(
              color: SkyColors.cyan,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.35,
            children: [
              _AgentTile(
                icon: Icons.chat_bubble_rounded,
                title: 'AI Chat & Voice',
                subtitle: 'Native on phone • Multilingual',
                color: SkyColors.cyan,
                onTap: () => onNavigateTab(1),
              ),
              _AgentTile(
                icon: Icons.desktop_windows_rounded,
                title: 'Computer Agent',
                subtitle: paired ? 'Ready • Desktop linked' : 'Pair desktop first',
                color: SkyColors.green,
                onTap: () => onNavigateTab(2),
              ),
              _AgentTile(
                icon: Icons.language_rounded,
                title: 'Browser Agent',
                subtitle: 'Search & Playwright tasks',
                color: SkyColors.amber,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BrowserAgentScreen()),
                ),
              ),
              _AgentTile(
                icon: Icons.code_rounded,
                title: 'Coding Agent',
                subtitle: 'Generate & review code',
                color: SkyColors.orange,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CodingAgentScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Icon(
                paired ? Icons.cast_connected_rounded : Icons.qr_code_scanner_rounded,
                color: paired ? SkyColors.green : SkyColors.cyan,
              ),
              title: Text(
                paired ? 'Paired: ${ctrl.pairing.host}' : 'Pair SKYPILOT Desktop',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                paired
                    ? 'Tap to inspect health, audit logs, or disconnect.'
                    : 'Connect phone to desktop via HTTP + WebSocket.',
                style: const TextStyle(color: SkyColors.textMuted, fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right_rounded, color: SkyColors.textMuted),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PairingScreen()),
              ),
            ),
          ),
          if (!ctrl.providerConfigured) ...[
            const SizedBox(height: 10),
            Card(
              color: const Color(0xFF211A03),
              child: ListTile(
                leading: const Icon(Icons.key_rounded, color: SkyColors.amber),
                title: const Text('Add Your API Key', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text(
                  'Configure Gemini, OpenRouter, OpenAI, Anthropic, or Ollama in Settings.',
                  style: TextStyle(fontSize: 12),
                ),
                trailing: TextButton(
                  onPressed: () => onNavigateTab(4),
                  child: const Text('Open'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AgentTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AgentTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Ink(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SkyColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 28),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(color: SkyColors.textMuted, fontSize: 11)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
