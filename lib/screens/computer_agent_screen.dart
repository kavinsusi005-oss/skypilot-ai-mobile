import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/security/permission_guard.dart';
import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';
import '../widgets/confirmation_sheet.dart';
import '../widgets/status_pill.dart';
import 'pairing_screen.dart';

class ComputerAgentScreen extends StatefulWidget {
  const ComputerAgentScreen({super.key});

  @override
  State<ComputerAgentScreen> createState() => _ComputerAgentScreenState();
}

class _ComputerAgentScreenState extends State<ComputerAgentScreen> {
  final _cmdCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _cmdCtrl.dispose();
    super.dispose();
  }

  Future<void> _dispatch([String? override]) async {
    final cmd = (override ?? _cmdCtrl.text).trim();
    if (cmd.isEmpty) return;
    final ctrl = context.read<AppController>();

    if (!ctrl.desktop.isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pair your SKYPILOT AI Desktop first.')),
      );
      return;
    }

    final assessment = PermissionGuard.assessDesktopCommand(
      cmd,
      requireConfirmations: ctrl.requireConfirmations,
    );
    if (assessment.blocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: SkyColors.red, content: Text(assessment.reason)),
      );
      return;
    }
    if (assessment.requiresConfirmation) {
      final ok = await showPermissionConfirmation(context, command: cmd, assessment: assessment);
      if (!ok || !mounted) return;
    }

    _cmdCtrl.clear();
    setState(() => _sending = true);
    await ctrl.dispatchDesktopTask(cmd, agentMode: 'computer');
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    final linked = ctrl.desktop.isConnected;

    return Scaffold(
      appBar: AppBar(
        title: const Text('COMPUTER AGENT'),
        actions: [
          IconButton(
            icon: const Icon(Icons.link_rounded),
            tooltip: 'Desktop Pairing',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PairingScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        StatusPill(
                          label: linked ? 'DESKTOP ONLINE' : 'NOT PAIRED',
                          color: linked ? SkyColors.green : SkyColors.amber,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          linked
                              ? 'Connected to ${ctrl.pairing.host}:${ctrl.pairing.port}'
                              : 'Desktop mouse, keyboard & app automation run on your paired Windows PC.',
                          style: const TextStyle(color: SkyColors.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  if (!linked)
                    ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PairingScreen()),
                      ),
                      child: const Text('Pair'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _cmdCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Remote Desktop Command',
              hintText: 'e.g. Open WhatsApp, or Open Notepad and type hello…',
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(label: const Text('Open Notepad'), onPressed: () => _dispatch('Open Notepad')),
              ActionChip(label: const Text('Open WhatsApp'), onPressed: () => _dispatch('Open WhatsApp')),
              ActionChip(label: const Text('Screenshot'), onPressed: () => _dispatch('Take a screenshot and summarize')),
              ActionChip(label: const Text('System Stats'), onPressed: () => _dispatch('Show system stats')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: _sending
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.play_arrow_rounded),
                  label: const Text('Run on Desktop'),
                  onPressed: _sending ? null : _dispatch,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: linked ? () => ctrl.desktop.sendCommand('pause') : null,
                child: const Text('Pause'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: SkyColors.red,
                  side: const BorderSide(color: SkyColors.red),
                ),
                onPressed: () => ctrl.emergencyStop(),
                child: const Text('STOP'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'REAL-TIME EXECUTION TIMELINE',
            style: TextStyle(
              color: SkyColors.cyan,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          const SizedBox(height: 8),
          if (ctrl.liveEvents.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'Live WebSocket events from your desktop agent will stream here.',
                  style: TextStyle(color: SkyColors.textMuted, fontSize: 12),
                ),
              ),
            )
          else
            ...ctrl.liveEvents.take(25).map((e) {
              final type = (e['type'] ?? 'event').toString().toUpperCase();
              final msg = (e['message'] ?? e['summary'] ?? e['explanation'] ?? e['tool'] ?? '').toString();
              return Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  dense: true,
                  leading: StatusPill(label: type, color: type == 'ERROR' ? SkyColors.red : SkyColors.cyan),
                  title: Text(msg.isEmpty ? e.toString() : msg, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
              );
            }),
        ],
      ),
    );
  }
}
