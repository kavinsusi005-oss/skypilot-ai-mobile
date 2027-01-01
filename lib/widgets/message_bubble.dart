import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/skypilot_theme.dart';
import '../models/chat_message.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onSpeak;

  const MessageBubble({
    super.key,
    required this.message,
    this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    final isError = message.badge == 'error';
    final bg = isUser
        ? const Color(0xFF03283D)
        : isError
            ? const Color(0xFF2B0B14)
            : SkyColors.card;
    final border = isUser
        ? SkyColors.cyan.withValues(alpha: 0.65)
        : isError
            ? SkyColors.red.withValues(alpha: 0.7)
            : SkyColors.borderBright;
    final roleColor = isUser
        ? SkyColors.green
        : isError
            ? SkyColors.red
            : SkyColors.cyan;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(13),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isUser ? 14 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 14),
          ),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isUser ? 'YOU' : 'SKYPILOT AI',
                  style: TextStyle(
                    color: roleColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
                if (message.badge.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFF022233),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: SkyColors.border),
                    ),
                    child: Text(
                      message.badge,
                      style: const TextStyle(color: SkyColors.textMuted, fontSize: 9),
                    ),
                  ),
                ],
                const Spacer(),
                if (!isUser && onSpeak != null)
                  IconButton(
                    icon: const Icon(Icons.volume_up_rounded, size: 15, color: SkyColors.textMuted),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: 'Speak',
                    onPressed: onSpeak,
                  ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.copy_rounded, size: 14, color: SkyColors.textDim),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Copy',
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: message.content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Copied to clipboard'), duration: Duration(seconds: 1)),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            SelectableText(
              message.content,
              style: const TextStyle(color: SkyColors.textPrimary, fontSize: 14, height: 1.42),
            ),
          ],
        ),
      ),
    );
  }
}
