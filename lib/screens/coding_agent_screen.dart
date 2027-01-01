import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';

class CodingAgentScreen extends StatefulWidget {
  const CodingAgentScreen({super.key});

  @override
  State<CodingAgentScreen> createState() => _CodingAgentScreenState();
}

class _CodingAgentScreenState extends State<CodingAgentScreen> {
  final _promptCtrl = TextEditingController();
  String _language = 'Python';
  String _output = '';
  bool _busy = false;
  bool _runOnDesktop = false;

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) return;
    final ctrl = context.read<AppController>();

    setState(() {
      _busy = true;
      _output = '';
    });

    if (_runOnDesktop) {
      if (!ctrl.desktop.isConnected) {
        setState(() {
          _busy = false;
          _output = 'Desktop is not paired. Turn off "Run on Desktop" to generate code directly on your phone.';
        });
        return;
      }
      final res = await ctrl.dispatchDesktopTask('[$_language] $prompt', agentMode: 'coding');
      if (mounted) {
        setState(() {
          _busy = false;
          _output = res.summary;
        });
      }
      return;
    }

    try {
      final reply = await ctrl.llm.chat(
        provider: ctrl.provider,
        model: ctrl.model,
        ollamaBaseUrl: ctrl.ollamaBaseUrl,
        customBaseUrl: ctrl.customBaseUrl,
        systemPrompt:
            'You are an expert $_language engineer inside SKYPILOT AI Mobile. Return clean, runnable code with brief explanation.',
        messages: [
          {'role': 'user', 'content': prompt}
        ],
      );
      if (mounted) setState(() => _output = reply);
    } catch (e) {
      if (mounted) setState(() => _output = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CODING AGENT')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _language,
                  decoration: const InputDecoration(labelText: 'Language'),
                  items: const ['Python', 'Dart / Flutter', 'JavaScript', 'Java', 'C', 'C++', 'HTML/CSS']
                      .map((l) => DropdownMenuItem(value: l, child: Text(l)))
                      .toList(),
                  onChanged: (v) => setState(() => _language = v ?? 'Python'),
                ),
              ),
              const SizedBox(width: 10),
              FilterChip(
                label: const Text('Run on PC'),
                selected: _runOnDesktop,
                onSelected: (v) => setState(() => _runOnDesktop = v),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _promptCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Coding Task',
              hintText: 'e.g. Write a CLI calculator or explain async/await…',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            icon: _busy
                ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.code_rounded),
            label: Text(_runOnDesktop ? 'Execute in Desktop Workspace' : 'Generate on Phone'),
            onPressed: _busy ? null : _generate,
          ),
          if (_output.isNotEmpty) ...[
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          'OUTPUT',
                          style: TextStyle(color: SkyColors.cyan, fontWeight: FontWeight.w800, fontSize: 11),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: _output));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Code copied')),
                            );
                          },
                        ),
                      ],
                    ),
                    SelectableText(
                      _output,
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5, height: 1.45),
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
