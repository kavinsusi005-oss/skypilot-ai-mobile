import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants/app_constants.dart';
import '../core/security/secure_vault.dart';
import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late String _provider;
  late String _model;
  late String _language;
  late bool _voiceReplies;
  late bool _confirmations;

  final _apiKeyCtrl = TextEditingController();
  final _ollamaCtrl = TextEditingController();
  final _customCtrl = TextEditingController();

  bool _obscureKey = true;
  bool _testing = false;
  String _storedKeyMasked = 'Not configured';
  String _testStatus = '';

  @override
  void initState() {
    super.initState();
    final ctrl = context.read<AppController>();
    _provider = ctrl.provider;
    _model = ctrl.model;
    _language = ctrl.language;
    _voiceReplies = ctrl.voiceRepliesEnabled;
    _confirmations = ctrl.requireConfirmations;
    _ollamaCtrl.text = ctrl.ollamaBaseUrl;
    _customCtrl.text = ctrl.customBaseUrl;
    _loadMaskedKey();
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _ollamaCtrl.dispose();
    _customCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMaskedKey() async {
    final vault = context.read<AppController>().vault;
    final key = await vault.getSecret(SecureVault.providerKeySlot(_provider));
    if (mounted) {
      setState(() => _storedKeyMasked = SecureVault.mask(key));
    }
  }

  Future<void> _save() async {
    final ctrl = context.read<AppController>();
    await ctrl.saveSettings(
      newProvider: _provider,
      newModel: _model,
      newApiKey: _apiKeyCtrl.text.trim(),
      newLanguage: _language,
      newOllamaUrl: _ollamaCtrl.text.trim(),
      newCustomUrl: _customCtrl.text.trim(),
      newVoiceReplies: _voiceReplies,
      newConfirmations: _confirmations,
    );
    _apiKeyCtrl.clear();
    await _loadMaskedKey();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved securely.')),
    );
  }

  Future<void> _test() async {
    final ctrl = context.read<AppController>();
    await _save();
    if (!mounted) return;
    setState(() {
      _testing = true;
      _testStatus = 'Testing AI connection…';
    });
    final res = await ctrl.llm.testConnection(
      provider: _provider,
      model: _model,
      ollamaBaseUrl: _ollamaCtrl.text.trim(),
      customBaseUrl: _customCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _testing = false;
      _testStatus = res.message;
    });
  }

  Future<void> _showInstalledApps() async {
    final ctrl = context.read<AppController>();
    final apps = await ctrl.device.listInstalledApps();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: SkyColors.surface,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.65,
        builder: (_, sc) => Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'INSTALLED APPS',
                style: TextStyle(color: SkyColors.cyan, fontWeight: FontWeight.w800, letterSpacing: 1.1),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: apps.isEmpty
                  ? const Center(child: Text('No launchable apps detected.'))
                  : ListView.builder(
                      controller: sc,
                      itemCount: apps.length,
                      itemBuilder: (_, i) {
                        final app = apps[i];
                        return ListTile(
                          leading: const Icon(Icons.apps_rounded, color: SkyColors.cyan),
                          title: Text(app['label'] ?? ''),
                          subtitle: Text(app['package'] ?? '', style: const TextStyle(fontSize: 11, color: SkyColors.textDim)),
                          trailing: TextButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              ctrl.device.openApp(app['package'] ?? app['label'] ?? '');
                            },
                            child: const Text('Open'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    final models = AppConstants.defaultModels[_provider] ?? ['default'];
    if (!models.contains(_model)) _model = models.first;
    final keyUrl = AppConstants.providerKeyUrls[_provider];

    return Scaffold(
      appBar: AppBar(title: const Text('SETTINGS & SECURITY')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AI PROVIDER & BYOK VAULT',
                    style: TextStyle(color: SkyColors.cyan, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _provider,
                    decoration: const InputDecoration(labelText: 'Provider'),
                    items: AppConstants.providers
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text(AppConstants.providerLabels[p] ?? p),
                            ))
                        .toList(),
                    onChanged: (val) {
                      if (val == null) return;
                      setState(() {
                        _provider = val;
                        _model = (AppConstants.defaultModels[val] ?? ['default']).first;
                      });
                      _loadMaskedKey();
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _model,
                    decoration: const InputDecoration(labelText: 'Model'),
                    items: models.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                    onChanged: (val) => setState(() => _model = val ?? models.first),
                  ),
                  if (_provider != 'ollama') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _apiKeyCtrl,
                      obscureText: _obscureKey,
                      decoration: InputDecoration(
                        labelText: 'API Key (Encrypted in Keystore/Keychain)',
                        hintText: 'Leave blank to keep existing key',
                        suffixIcon: IconButton(
                          icon: Icon(_obscureKey ? Icons.visibility : Icons.visibility_off),
                          onPressed: () => setState(() => _obscureKey = !_obscureKey),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Stored: $_storedKeyMasked',
                            style: const TextStyle(color: SkyColors.textMuted, fontSize: 11),
                          ),
                        ),
                        if (keyUrl != null)
                          TextButton(
                            onPressed: () => launchUrl(Uri.parse(keyUrl), mode: LaunchMode.externalApplication),
                            child: const Text('Get API Key'),
                          ),
                        TextButton(
                          onPressed: () async {
                            await context.read<AppController>().removeApiKey(_provider);
                            await _loadMaskedKey();
                          },
                          child: const Text('Clear', style: TextStyle(color: SkyColors.red)),
                        ),
                      ],
                    ),
                  ],
                  if (_provider == 'ollama') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _ollamaCtrl,
                      decoration: const InputDecoration(labelText: 'Ollama LAN Base URL'),
                    ),
                  ],
                  if (_provider == 'custom') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _customCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Custom OpenAI-Compatible Base URL',
                        hintText: 'https://api.groq.com/openai/v1',
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(onPressed: _save, child: const Text('Save Settings')),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton(
                        onPressed: _testing ? null : _test,
                        child: Text(_testing ? 'Testing…' : 'Test'),
                      ),
                    ],
                  ),
                  if (_testStatus.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(_testStatus, style: const TextStyle(color: SkyColors.green, fontSize: 12)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'LANGUAGE, VOICE & SECURITY',
                    style: TextStyle(color: SkyColors.cyan, fontWeight: FontWeight.w800, fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _language,
                    decoration: const InputDecoration(labelText: 'Preferred Language'),
                    items: AppConstants.languages
                        .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                        .toList(),
                    onChanged: (v) => setState(() => _language = v ?? 'auto'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Speak AI replies aloud (TTS)'),
                    value: _voiceReplies,
                    onChanged: (v) => setState(() => _voiceReplies = v),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Require authorization before risky desktop actions'),
                    value: _confirmations,
                    onChanged: (v) => setState(() => _confirmations = v),
                  ),
                ],
              ),
            ),
          ),
          if (ctrl.device.isSupported) ...[
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PHONE APP CONTROL & PERMISSIONS (ANDROID)',
                      style: TextStyle(color: SkyColors.cyan, fontWeight: FontWeight.w800, fontSize: 11),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Allow phone app & device commands'),
                      subtitle: const Text(
                        'Open installed apps, set alarms/timers, flashlight, volume, maps & drafts.',
                        style: TextStyle(fontSize: 11, color: SkyColors.textMuted),
                      ),
                      value: ctrl.phoneControlEnabled,
                      onChanged: (v) => ctrl.setPhoneControlEnabled(v),
                    ),
                    const Divider(height: 16),
                    Row(
                      children: [
                        Icon(
                          ctrl.accessibilityEnabled ? Icons.verified_user_rounded : Icons.security_rounded,
                          color: ctrl.accessibilityEnabled ? SkyColors.green : SkyColors.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ctrl.accessibilityEnabled
                                    ? 'Accessibility Agent: ENABLED'
                                    : 'Accessibility Agent: OFF (Optional)',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                              ),
                              const Text(
                                'Lets SKYPILOT tap, scroll, press Back/Home, read labels & type across apps. Never reads passwords.',
                                style: TextStyle(fontSize: 11, color: SkyColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.accessibility_new_rounded, size: 18),
                            label: Text(ctrl.accessibilityEnabled ? 'Manage Permission' : 'Enable Accessibility'),
                            onPressed: () async {
                              await ctrl.device.openAccessibilitySettings();
                              await Future<void>.delayed(const Duration(seconds: 1));
                              await ctrl.refreshAccessibilityStatus();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: _showInstalledApps,
                          child: const Text('Apps'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
