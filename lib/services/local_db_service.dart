import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/task_record.dart';

/// Local persistent SQLite database for conversations, tasks, and notifications.
class LocalDbService {
  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = p.join(await getDatabasesPath(), 'skypilot_mobile.db');
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE conversations (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            mode TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE messages (
            id TEXT PRIMARY KEY,
            conversation_id TEXT NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            badge TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL,
            FOREIGN KEY (conversation_id) REFERENCES conversations(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            goal TEXT NOT NULL,
            agent_mode TEXT NOT NULL,
            target TEXT NOT NULL,
            status TEXT NOT NULL,
            summary TEXT NOT NULL DEFAULT '',
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE notifications (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            body TEXT NOT NULL,
            level TEXT NOT NULL,
            read INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_msg_conv ON messages(conversation_id, created_at)');
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
    return _db!;
  }

  Future<void> upsertConversation(Conversation conv) async {
    final db = await database;
    await db.insert('conversations', conv.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Conversation>> listConversations({int limit = 50}) async {
    final db = await database;
    final rows = await db.query('conversations', orderBy: 'updated_at DESC', limit: limit);
    return rows.map(Conversation.fromMap).toList();
  }

  Future<void> deleteConversation(String id) async {
    final db = await database;
    await db.delete('conversations', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> addMessage(ChatMessage msg) async {
    final db = await database;
    await db.insert('messages', msg.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    await db.update(
      'conversations',
      {'updated_at': msg.createdAt.toIso8601String()},
      where: 'id = ?',
      whereArgs: [msg.conversationId],
    );
  }

  Future<List<ChatMessage>> getMessages(String conversationId) async {
    final db = await database;
    final rows = await db.query(
      'messages',
      where: 'conversation_id = ?',
      whereArgs: [conversationId],
      orderBy: 'created_at ASC',
    );
    return rows.map(ChatMessage.fromMap).toList();
  }

  Future<void> upsertTask(TaskRecord task) async {
    final db = await database;
    await db.insert('tasks', task.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<TaskRecord>> listTasks({int limit = 100}) async {
    final db = await database;
    final rows = await db.query('tasks', orderBy: 'created_at DESC', limit: limit);
    return rows.map(TaskRecord.fromMap).toList();
  }

  Future<void> addNotification(AppNotificationItem item) async {
    final db = await database;
    await db.insert('notifications', item.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<AppNotificationItem>> listNotifications({int limit = 100}) async {
    final db = await database;
    final rows = await db.query('notifications', orderBy: 'created_at DESC', limit: limit);
    return rows.map(AppNotificationItem.fromMap).toList();
  }

  Future<void> markAllNotificationsRead() async {
    final db = await database;
    await db.update('notifications', {'read': 1});
  }
}
