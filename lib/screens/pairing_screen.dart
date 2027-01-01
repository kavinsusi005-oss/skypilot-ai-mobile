import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../models/desktop_pairing.dart';
import '../services/app_controller.dart';
import '../widgets/status_pill.dart';

class PairingScreen extends StatefulWidget {
  const PairingScreen({super.key});

  @override
  State<PairingScreen> createState() => _PairingScreenState();
}

class _PairingScreenState extends State<PairingScreen> {
  late final TextEditingController _hostCtrl;
  late final TextEditingController _portCtrl;
  final _tokenCtrl = TextEditingController();
  bool _useTls = false;
  bool _connecting = false;
  String _statusMsg = '';

  @override
  void initState() {
    super.initState();
    final p = context.read<AppController>().pairing;
    _hostCtrl = TextEditingController(text: p.host);
    _portCtrl = TextEditingController(text: p.port.toString());
    _useTls = p.useTls;
  }

  @override
  void dispose() {
    _hostCtrl.dispose();
    _portCtrl.dispose();
    _tokenCtrl.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final host = _hostCtrl.text.trim();
    final port = int.tryParse(_portCtrl.text.trim()) ?? 8765;
    if (host.isEmpty) {
      setState(() => _statusMsg = 'Enter your desktop IP address or hostname.');
      return;
    }
    setState(() {
      _connecting = true;
      _statusMsg = 'Connecting to desktop bridge…';
    });

    final ctrl = context.read<AppController>();
    final health = await ctrl.pairDesktop(
      DesktopPairing(host: host, port: port, useTls: _useTls),
      token: _tokenCtrl.text.trim(),
    );
    _tokenCtrl.clear();
    if (!mounted) return;
    setState(() {
      _connecting = false;
      _statusMsg = health.ok
          ? 'Connected to ${health.app} (${health.provider}:${health.model})'
          : 'Failed: ${health.error}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    final linked = ctrl.desktop.isConnected;

    return Scaffold(
      appBar: AppBar(title: const Text('DESKTOP PAIRING')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Connection Status', style: TextStyle(fontWeight: FontWeight.w700)),
                      const Spacer(),
                      StatusPill(
                        label: linked ? 'CONNECTED' : 'DISCONNECTED',
                        color: linked ? SkyColors.green : SkyColors.red,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'On your PC, run SKYPILOT AI Desktop with SKYPILOT_API_ENABLED=true '
                    'and enter its local network IP below.',
                    style: TextStyle(color: SkyColors.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _hostCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Desktop Host / IP',
                      hintText: '192.168.1.100',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _portCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Port', hintText: '8765'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _tokenCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Pairing Token (Optional)',
                      hintText: 'Stored securely in Keystore / Keychain',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use Encrypted TLS (https / wss)'),
                    subtitle: const Text(
                      'Recommended for any non-localhost or remote connection.',
                      style: TextStyle(fontSize: 11, color: SkyColors.textMuted),
                    ),
                    value: _useTls,
                    onChanged: (v) => setState(() => _useTls = v),
                  ),
                  if (_statusMsg.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      _statusMsg,
                      style: TextStyle(
                        color: linked ? SkyColors.green : SkyColors.amber,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: _connecting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.link_rounded),
                          label: Text(_connecting ? 'Connecting…' : 'Connect'),
                          onPressed: _connecting ? null : _connect,
                        ),
                      ),
                      if (linked) ...[
                        const SizedBox(width: 10),
                        OutlinedButton(
                          onPressed: () => ctrl.disconnectDesktop(),
                          child: const Text('Disconnect'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SECURITY NOTICE', style: TextStyle(color: SkyColors.amber, fontWeight: FontWeight.w800, fontSize: 11)),
                  SizedBox(height: 6),
                  Text(
                    'SKYPILOT AI Desktop binds to 127.0.0.1 by default. Never expose it directly to the public internet. '
                    'See docs/DESKTOP_INTEGRATION_PROPOSAL.md for the recommended token auth & TLS upgrade.',
                    style: TextStyle(color: SkyColors.textMuted, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
