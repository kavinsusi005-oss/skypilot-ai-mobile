import 'package:flutter_test/flutter_test.dart';
import 'package:skypilot_ai_mobile/models/chat_message.dart';
import 'package:skypilot_ai_mobile/models/desktop_pairing.dart';
import 'package:skypilot_ai_mobile/models/task_record.dart';

void main() {
  test('DesktopPairing builds HTTP/HTTPS and WS/WSS URLs correctly', () {
    const plain = DesktopPairing(host: '192.168.1.50', port: 8765, useTls: false);
    expect(plain.httpBaseUrl, 'http://192.168.1.50:8765');
    expect(plain.wsUrl, 'ws://192.168.1.50:8765/ws');

    const secure = DesktopPairing(host: 'desktop.local', port: 8443, useTls: true);
    expect(secure.httpBaseUrl, 'https://desktop.local:8443');
    expect(secure.wsUrl, 'wss://desktop.local:8443/ws');
  });

  test('ChatMessage round-trips to/from SQLite map', () {
    final now = DateTime.utc(2027, 1, 1, 12, 0);
    final msg = ChatMessage(
      id: 'm1',
      conversationId: 'c1',
      role: 'assistant',
      content: 'Hello from SKYPILOT AI',
      badge: 'mobile',
      createdAt: now,
    );
    final restored = ChatMessage.fromMap(msg.toMap());
    expect(restored.id, 'm1');
    expect(restored.content, msg.content);
    expect(restored.badge, 'mobile');
  });

  test('DesktopHealth parses FastAPI /health payload', () {
    final health = DesktopHealth.fromJson({
      'status': 'ok',
      'app': 'SKYPILOT AI',
      'provider': 'gemini',
      'model': 'gemini-3.5-flash-lite',
      'provider_configured': true,
      'computer_control_enabled': true,
      'emergency_stop': false,
    });
    expect(health.ok, isTrue);
    expect(health.provider, 'gemini');
    expect(health.providerConfigured, isTrue);
    expect(health.emergencyStop, isFalse);
  });

  test('TaskRecord parses desktop task JSON', () {
    final task = TaskRecord.fromMap({
      'id': 't1',
      'goal': 'Open Notepad',
      'agent_mode': 'computer',
      'status': 'completed',
      'result_summary': 'Opened Notepad.',
      'created_at': '2027-01-01T12:00:00Z',
    });
    expect(task.id, 't1');
    expect(task.status, 'completed');
    expect(task.summary, 'Opened Notepad.');
  });
}
