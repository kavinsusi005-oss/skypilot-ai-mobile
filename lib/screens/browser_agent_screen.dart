import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/security/permission_guard.dart';
import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';

class BrowserAgentScreen extends StatefulWidget {
  const BrowserAgentScreen({super.key});

  @override
  State<BrowserAgentScreen> createState() => _BrowserAgentScreenState();
}

class _BrowserAgentScreenState extends State<BrowserAgentScreen> {
  final _inputCtrl = TextEditingController();
  bool _useDesktop = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _openNative() async {
    final raw = _inputCtrl.text.trim();
    if (raw.isEmpty) return;
    final uri = PermissionGuard.normalizeSafeWebUrl(raw) ??
        Uri.parse('https://duckduckgo.com/?q=${Uri.encodeQueryComponent(raw)}');
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _runBrowserAgent() async {
    final goal = _inputCtrl.text.trim();
    if (goal.isEmpty) return;
    final ctrl = context.read<AppController>();

    if (_useDesktop) {
      if (!ctrl.desktop.isConnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pair your desktop to run Playwright browser automation.')),
        );
        return;
      }
      await ctrl.dispatchDesktopTask(goal, agentMode: 'browser');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sent to Desktop Browser Agent. Check Tasks for progress.')),
        );
      }
    } else {
      await _openNative();
    }
  }

  @override
  Widget build(BuildContext context) {
    final linked = context.watch<AppController>().desktop.isConnected;
    return Scaffold(
      appBar: AppBar(title: const Text('BROWSER AGENT')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Execution Target', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_useDesktop ? 'Desktop Playwright Agent' : 'Phone Browser (Native)'),
                    subtitle: Text(
                      _useDesktop
                          ? (linked
                              ? 'Runs full DOM automation, extraction & tabs on your PC.'
                              : 'Requires paired SKYPILOT AI Desktop.')
                          : 'Opens validated http/https URLs or web search directly on your phone.',
                      style: const TextStyle(color: SkyColors.textMuted, fontSize: 12),
                    ),
                    value: _useDesktop,
                    onChanged: (v) => setState(() => _useDesktop = v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _inputCtrl,
            decoration: InputDecoration(
              labelText: _useDesktop ? 'Web Task Goal' : 'URL or Search Query',
              hintText: _useDesktop
                  ? 'e.g. Search Flutter docs and summarize navigation'
                  : 'e.g. flutter.dev or latest AI news',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            icon: Icon(_useDesktop ? Icons.rocket_launch_rounded : Icons.open_in_browser_rounded),
            label: Text(_useDesktop ? 'Run on Desktop Playwright' : 'Open on Phone'),
            onPressed: _runBrowserAgent,
          ),
          const SizedBox(height: 16),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SiteChip(label: 'Google', url: 'https://www.google.com'),
              _SiteChip(label: 'GitHub', url: 'https://github.com'),
              _SiteChip(label: 'YouTube', url: 'https://www.youtube.com'),
              _SiteChip(label: 'Wikipedia', url: 'https://www.wikipedia.org'),
            ],
          ),
        ],
      ),
    );
  }
}

class _SiteChip extends StatelessWidget {
  final String label;
  final String url;
  const _SiteChip({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
    );
  }
}
