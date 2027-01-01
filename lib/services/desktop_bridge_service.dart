import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/desktop_pairing.dart';
import '../models/task_record.dart';

/// Client for the existing SKYPILOT AI Desktop FastAPI + WebSocket API contract:
///   GET  /health
///   GET  /tasks?limit=50
///   POST /tasks   {"goal": "...", "agent_mode": "computer|browser|coding"}
///   GET  /audit?limit=100
///   POST /stop
///   WS   /ws      (receives real-time events; sends {"command": "pause"|"resume"|"stop"})
///
/// NOTE: Sends optional Authorization Bearer header if a pairing token is stored.
/// See docs/DESKTOP_INTEGRATION_PROPOSAL.md for optional desktop-side auth/TLS upgrades.
class DesktopBridgeService {
  DesktopPairing? _pairing;
  String _token = '';
  WebSocketChannel? _channel;
  StreamSubscription? _wsSub;
  final _eventController = StreamController<Map<String, dynamic>>.broadcast();
  final http.Client _client;

  bool _connected = false;
  DesktopHealth? _lastHealth;

  DesktopBridgeService({http.Client? client}) : _client = client ?? http.Client();

  bool get isConnected => _connected;
  DesktopPairing? get pairing => _pairing;
  DesktopHealth? get lastHealth => _lastHealth;
  Stream<Map<String, dynamic>> get events => _eventController.stream;

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        if (_token.isNotEmpty) 'Authorization': 'Bearer $_token',
      };

  Future<DesktopHealth> checkHealth(DesktopPairing target, {String token = ''}) async {
    try {
      final uri = Uri.parse('${target.httpBaseUrl}/health');
      final headers = <String, String>{
        if (token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final resp = await _client.get(uri, headers: headers).timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) {
        return DesktopHealth(ok: false, error: 'HTTP ${resp.statusCode}: ${resp.body}');
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      return DesktopHealth.fromJson(data);
    } catch (e) {
      return DesktopHealth(ok: false, error: e.toString());
    }
  }

  Future<DesktopHealth> connect(DesktopPairing target, {String token = ''}) async {
    await disconnect();
    _pairing = target;
    _token = token.trim();

    final health = await checkHealth(target, token: _token);
    _lastHealth = health;
    if (!health.ok) {
      _connected = false;
      return health;
    }

    try {
      final wsUri = Uri.parse(
        _token.isEmpty
            ? target.wsUrl
            : '${target.wsUrl}?token=${Uri.encodeQueryComponent(_token)}',
      );
      _channel = WebSocketChannel.connect(wsUri);
      _wsSub = _channel!.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw.toString());
            if (decoded is Map<String, dynamic>) {
              _eventController.add(decoded);
            }
          } catch (_) {}
        },
        onDone: () {
          _connected = false;
          _eventController.add({'type': 'disconnected', 'message': 'Desktop WebSocket closed.'});
        },
        onError: (err) {
          _connected = false;
          _eventController.add({'type': 'error', 'message': 'WebSocket error: $err'});
        },
      );
      _connected = true;
      _eventController.add({'type': 'connected', 'message': 'Paired with ${health.app}'});
      return health;
    } catch (e) {
      _connected = false;
      return DesktopHealth(ok: false, error: 'WebSocket failed: $e');
    }
  }

  Future<void> disconnect() async {
    _connected = false;
    await _wsSub?.cancel();
    _wsSub = null;
    try {
      await _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _eventController.add({'type': 'disconnected', 'message': 'Disconnected securely.'});
  }

  Future<Map<String, dynamic>> submitTask(String goal, {String agentMode = 'computer'}) async {
    if (_pairing == null || !_connected) {
      throw StateError('Desktop is not connected. Pair your desktop in Device Pairing first.');
    }
    final uri = Uri.parse('${_pairing!.httpBaseUrl}/tasks');
    final resp = await _client
        .post(
          uri,
          headers: _headers(),
          body: jsonEncode({'goal': goal, 'agent_mode': agentMode}),
        )
        .timeout(const Duration(minutes: 3));
    if (resp.statusCode >= 400) {
      throw StateError('Desktop task failed (HTTP ${resp.statusCode}): ${resp.body}');
    }
    return jsonDecode(resp.body) as Map<String, dynamic>;
  }

  Future<List<TaskRecord>> fetchTasks({int limit = 50}) async {
    if (_pairing == null || !_connected) return [];
    final uri = Uri.parse('${_pairing!.httpBaseUrl}/tasks?limit=$limit');
    final resp = await _client.get(uri, headers: _headers()).timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) return [];
    final raw = jsonDecode(resp.body) as List<dynamic>;
    return raw.whereType<Map<String, dynamic>>().map(TaskRecord.fromMap).toList();
  }

  Future<List<Map<String, dynamic>>> fetchAuditLogs({int limit = 60}) async {
    if (_pairing == null || !_connected) return [];
    final uri = Uri.parse('${_pairing!.httpBaseUrl}/audit?limit=$limit');
    final resp = await _client.get(uri, headers: _headers()).timeout(const Duration(seconds: 10));
    if (resp.statusCode != 200) return [];
    final raw = jsonDecode(resp.body) as List<dynamic>;
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  void sendCommand(String command) {
    if (_channel == null || !_connected) return;
    _channel!.sink.add(jsonEncode({'command': command}));
  }

  Future<void> emergencyStop() async {
    sendCommand('stop');
    if (_pairing == null) return;
    try {
      final uri = Uri.parse('${_pairing!.httpBaseUrl}/stop');
      await _client.post(uri, headers: _headers()).timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  void dispose() {
    disconnect();
    _eventController.close();
  }
}
