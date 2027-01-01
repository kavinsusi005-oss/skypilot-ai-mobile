import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';
import '../widgets/message_bubble.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _listening = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? override]) async {
    final text = (override ?? _input.text).trim();
    if (text.isEmpty) return;
    _input.clear();
    final ctrl = context.read<AppController>();
    await ctrl.sendChatMessage(text, badge: _listening ? 'voice' : 'mobile');
    _scrollToBottom();
  }

  Future<void> _toggleVoice() async {
    final ctrl = context.read<AppController>();
    if (_listening) {
      await ctrl.voice.stopListening();
      setState(() => _listening = false);
      return;
    }
    try {
      setState(() => _listening = true);
      await ctrl.voice.startListening(
        onResult: (words, isFinal) {
          setState(() => _input.text = words);
          if (isFinal && words.trim().isNotEmpty) {
            setState(() => _listening = false);
            _send(words);
          }
        },
      );
    } catch (e) {
      setState(() => _listening = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI CHAT'),
        actions: [
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: ctrl.language,
              dropdownColor: SkyColors.surface,
              style: const TextStyle(color: SkyColors.textSecondary, fontSize: 12),
              items: AppConstants.languages
                  .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value.split(' ').first)))
                  .toList(),
              onChanged: (val) {
                if (val == null) return;
                ctrl.saveSettings(
                  newProvider: ctrl.provider,
                  newModel: ctrl.model,
                  newLanguage: val,
                  newOllamaUrl: ctrl.ollamaBaseUrl,
                  newCustomUrl: ctrl.customBaseUrl,
                  newVoiceReplies: ctrl.voiceRepliesEnabled,
                  newConfirmations: ctrl.requireConfirmations,
                );
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_comment_outlined),
            tooltip: 'New Conversation',
            onPressed: () => ctrl.startNewConversation(mode: 'chat'),
          ),
        ],
      ),
      drawer: Drawer(
        backgroundColor: SkyColors.surface,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'CONVERSATIONS',
                  style: TextStyle(
                    color: SkyColors.cyan,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: ctrl.conversations.length,
                  itemBuilder: (_, i) {
                    final c = ctrl.conversations[i];
                    return ListTile(
                      selected: c.id == ctrl.activeConversationId,
                      title: Text(c.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: SkyColors.textDim),
                        onPressed: () => ctrl.deleteConversation(c.id),
                      ),
                      onTap: () {
                        ctrl.selectConversation(c.id);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ctrl.messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.auto_awesome_rounded, color: SkyColors.cyan, size: 40),
                          const SizedBox(height: 12),
                          const Text(
                            'Ask anything in English or your regional language',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: SkyColors.textSecondary, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              ActionChip(label: const Text('Hi'), onPressed: () => _send('Hi')),
                              ActionChip(label: const Text('Open WhatsApp'), onPressed: () => _send('open whatsapp')),
                              ActionChip(label: const Text('Battery'), onPressed: () => _send('battery')),
                              ActionChip(label: const Text('Flashlight On'), onPressed: () => _send('flashlight on')),
                              ActionChip(
                                label: const Text('தமிழ்'),
                                onPressed: () => _send('வணக்கம்! நீங்கள் யார்?'),
                              ),
                              ActionChip(
                                label: const Text('हिन्दी'),
                                onPressed: () => _send('नमस्ते! आप कौन हैं?'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(14),
                    itemCount: ctrl.messages.length,
                    itemBuilder: (_, i) {
                      final m = ctrl.messages[i];
                      return MessageBubble(
                        message: m,
                        onSpeak: () => ctrl.voice.speak(m.content),
                      );
                    },
                  ),
          ),
          if (ctrl.isBusy)
            const LinearProgressIndicator(
              minHeight: 2,
              backgroundColor: SkyColors.surface,
              color: SkyColors.cyan,
            ),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              decoration: const BoxDecoration(
                color: SkyColors.surface,
                border: Border(top: BorderSide(color: SkyColors.border)),
              ),
              child: Row(
                children: [
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: _listening ? SkyColors.red : SkyColors.cardElevated,
                      foregroundColor: _listening ? Colors.white : SkyColors.cyan,
                    ),
                    icon: Icon(_listening ? Icons.stop_rounded : Icons.mic_rounded),
                    onPressed: _toggleVoice,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask SKYPILOT AI…',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF008EB3),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.send_rounded),
                    onPressed: ctrl.isBusy ? null : () => _send(),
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
