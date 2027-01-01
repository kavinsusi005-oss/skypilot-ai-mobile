class TaskRecord {
  final String id;
  final String goal;
  final String agentMode; // 'computer' | 'browser' | 'coding'
  final String target; // 'mobile' | 'desktop'
  final String status; // 'pending' | 'running' | 'completed' | 'failed' | 'cancelled'
  final String summary;
  final DateTime createdAt;

  const TaskRecord({
    required this.id,
    required this.goal,
    required this.agentMode,
    required this.target,
    required this.status,
    this.summary = '',
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'goal': goal,
        'agent_mode': agentMode,
        'target': target,
        'status': status,
        'summary': summary,
        'created_at': createdAt.toIso8601String(),
      };

  factory TaskRecord.fromMap(Map<String, dynamic> m) => TaskRecord(
        id: (m['id'] ?? '').toString(),
        goal: (m['goal'] ?? '').toString(),
        agentMode: (m['agent_mode'] ?? 'computer').toString(),
        target: (m['target'] ?? 'desktop').toString(),
        status: (m['status'] ?? 'pending').toString(),
        summary: (m['result_summary'] ?? m['summary'] ?? '').toString(),
        createdAt: DateTime.tryParse((m['created_at'] ?? '').toString()) ?? DateTime.now(),
      );
}

class AppNotificationItem {
  final String id;
  final String title;
  final String body;
  final String level; // 'info' | 'success' | 'warning' | 'error'
  final bool read;
  final DateTime createdAt;

  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    this.level = 'info',
    this.read = false,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'body': body,
        'level': level,
        'read': read ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  factory AppNotificationItem.fromMap(Map<String, dynamic> m) => AppNotificationItem(
        id: m['id'] as String,
        title: m['title'] as String,
        body: m['body'] as String,
        level: (m['level'] as String?) ?? 'info',
        read: (m['read'] as int?) == 1,
        createdAt: DateTime.tryParse((m['created_at'] as String?) ?? '') ?? DateTime.now(),
      );
}
