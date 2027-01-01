import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    final fmt = DateFormat('MMM d, HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('NOTIFICATIONS'),
        actions: [
          if (ctrl.alertItems.isNotEmpty)
            TextButton(
              onPressed: () => ctrl.markAlertsRead(),
              child: const Text('Mark read'),
            ),
        ],
      ),
      body: ctrl.alertItems.isEmpty
          ? const Center(
              child: Text(
                'No alerts yet. Completed tasks and security updates appear here.',
                style: TextStyle(color: SkyColors.textMuted),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: ctrl.alertItems.length,
              itemBuilder: (_, i) {
                final a = ctrl.alertItems[i];
                final color = a.level == 'error'
                    ? SkyColors.red
                    : a.level == 'success'
                        ? SkyColors.green
                        : SkyColors.cyan;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(Icons.notifications_active_outlined, color: color),
                    title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${a.body}\n${fmt.format(a.createdAt)}',
                        style: const TextStyle(color: SkyColors.textMuted, fontSize: 12)),
                    isThreeLine: true,
                  ),
                );
              },
            ),
    );
  }
}
