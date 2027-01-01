import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/skypilot_theme.dart';
import '../services/app_controller.dart';
import '../widgets/status_pill.dart';

class TasksScreen extends StatelessWidget {
  const TasksScreen({super.key});

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return SkyColors.green;
      case 'running':
        return SkyColors.cyan;
      case 'failed':
        return SkyColors.red;
      case 'cancelled':
        return SkyColors.amber;
      default:
        return SkyColors.textMuted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<AppController>();
    final fmt = DateFormat('MMM d, HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('TASK HISTORY'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded),
            tooltip: 'Sync from Desktop',
            onPressed: ctrl.desktop.isConnected ? () => ctrl.syncDesktopTasks() : null,
          ),
        ],
      ),
      body: ctrl.tasks.isEmpty
          ? const Center(
              child: Text(
                'No tasks recorded yet.\nRun a Computer, Browser, or Coding task to see it here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: SkyColors.textMuted),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: ctrl.tasks.length,
              itemBuilder: (_, i) {
                final t = ctrl.tasks[i];
                final color = _statusColor(t.status);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusPill(label: t.status.toUpperCase(), color: color),
                            const SizedBox(width: 8),
                            StatusPill(label: t.agentMode.toUpperCase(), color: SkyColors.textMuted),
                            const Spacer(),
                            Text(fmt.format(t.createdAt), style: const TextStyle(color: SkyColors.textDim, fontSize: 11)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(t.goal, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        if (t.summary.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(t.summary, style: const TextStyle(color: SkyColors.textMuted, fontSize: 12)),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
