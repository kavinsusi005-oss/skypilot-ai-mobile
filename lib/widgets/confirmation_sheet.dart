import 'package:flutter/material.dart';

import '../core/security/permission_guard.dart';
import '../core/theme/skypilot_theme.dart';

/// Authorization sheet shown before sensitive remote desktop operations.
Future<bool> showPermissionConfirmation(
  BuildContext context, {
  required String command,
  required PermissionAssessment assessment,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: SkyColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      side: BorderSide(color: SkyColors.amber, width: 1.2),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.shield_outlined, color: SkyColors.amber),
                const SizedBox(width: 8),
                Text(
                  'AUTHORIZATION REQUIRED (${assessment.risk.name.toUpperCase()})',
                  style: const TextStyle(
                    color: SkyColors.amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(assessment.reason, style: const TextStyle(color: SkyColors.textSecondary)),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SkyColors.bg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SkyColors.borderBright),
              ),
              child: Text(command, style: const TextStyle(color: SkyColors.textPrimary)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: const Text('Deny'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SkyColors.orange,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Authorize', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result == true;
}
