import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../core/constants/app_constants.dart';
import '../core/security/secure_vault.dart';
import '../models/chat_message.dart';
import '../models/conversation.dart';
import '../models/desktop_pairing.dart';
import '../models/task_record.dart';
import 'android_device_service.dart';
import 'desktop_bridge_service.dart';
import 'llm_service.dart';
import 'local_db_service.dart';
import 'mobile_action_router.dart';
import 'notification_service.dart';
import 'voice_service.dart';

/// Central reactive application state coordinating AI chat, voice, desktop bridge,
/// task history, notifications, and encrypted BYOK configuration.
class AppController extends ChangeNotifier {
  final SecureVault vault = SecureVault();
  final LocalDbService db = LocalDbService();
  final AndroidDeviceService device = AndroidDeviceService();
  final DesktopBridgeService desktop = DesktopBridgeService();
  final VoiceService voice = VoiceService();
  final NotificationService notifications = NotificationService();
  late final LlmService llm = LlmService(vault: vault);

  final _uuid = const Uuid();
  StreamSubscription? _desktopSub;

  bool initialized = false;
  bool onboardingDone = false;
  String provider = AppConstants.defaultProvider;
  String model = AppConstants.defaultModel;
  String language = 'auto';
  String ollamaBaseUrl = 'http://192.168.1.100:11434';
  String customBaseUrl = '';
  bool voiceRepliesEnabled = true;
  bool requireConfirmations = true;
  bool phoneControlEnabled = true;
  bool accessibilityEnabled = false;
  bool providerConfigured = false;
  String orbState = 'IDLE'; // IDLE | LISTENING | THINKING | ACTING | SPEAKING | STOPPED
  bool isBusy = false;

  DesktopPairing pairing = const DesktopPairing(host: AppConstants.defaultDesktopHost);
  List<Conversation> conversations = [];
  String? activeConversationId;
  List<ChatMessage> messages = [];
  List<TaskRecord> tasks = [];
  List<AppNotificationItem> alertItems = [];
  List<Map<String, dynamic>> liveEvents = [];

  int get unreadAlertsCount => alertItems.where((a) => !a.read).length;

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    onboardingDone = prefs.getBool('onboarding_done') ?? false;
    provider = prefs.getString('provider') ?? AppConstants.defaultProvider;
    model = prefs.getString('model') ?? AppConstants.defaultModel;
    language = prefs.getString('language') ?? 'auto';
    ollamaBaseUrl = prefs.getString('ollama_url') ?? ollamaBaseUrl;
    customBaseUrl = prefs.getString('custom_url') ?? '';
    voiceRepliesEnabled = prefs.getBool('voice_replies') ?? true;
    requireConfirmations = prefs.getBool('require_confirmations') ?? true;
    phoneControlEnabled = prefs.getBool('phone_control_enabled') ?? true;

    final savedHost = prefs.getString('desktop_host') ?? AppConstants.defaultDesktopHost;
    final savedPort = prefs.getInt('desktop_port') ?? AppConstants.defaultDesktopPort;
    final savedTls = prefs.getBool('desktop_tls') ?? false;
    pairing = DesktopPairing(host: savedHost, port: savedPort, useTls: savedTls);

    voice.ttsEnabled = voiceRepliesEnabled;
    voice.preferredLanguage = language;

    try {
      await notifications.init();
    } catch (_) {}

    try {
      providerConfigured = await llm.isConfigured(
        provider,
        ollamaUrl: ollamaBaseUrl,
        customUrl: customBaseUrl,
      );
    } catch (_) {
      providerConfigured = false;
    }

    try {
      conversations = await db.listConversations();
      tasks = await db.listTasks();
      alertItems = await db.listNotifications();
      if (conversations.isNotEmpty) {
        activeConversationId = conversations.first.id;
        messages = await db.getMessages(activeConversationId!);
      }
    } catch (_) {}

    try {
      accessibilityEnabled = await device.isAccessibilityEnabled();
    } catch (_) {
      accessibilityEnabled = false;
    }

    _desktopSub = desktop.events.listen(_onDesktopEvent);
    initialized = true;
    notifyListeners();
  }

  Future<void> refreshAccessibilityStatus() async {
    try {
      accessibilityEnabled = await device.isAccessibilityEnabled();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setPhoneControlEnabled(bool enabled) async {
    phoneControlEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('phone_control_enabled', enabled);
    notifyListeners();
  }

  void _onDesktopEvent(Map<String, dynamic> evt) {
    liveEvents.insert(0, {'ts': DateTime.now().toIso8601String(), ...evt});
    if (liveEvents.length > 80) liveEvents.removeLast();

    final type = (evt['type'] ?? '').toString();
    if (type == 'phase') {
      final phase = (evt['phase'] ?? '').toString().toUpperCase();
      orbState = phase == 'ACT' ? 'ACTING' : 'THINKING';
    } else if (type == 'done') {
      orbState = 'IDLE';
      _pushAlert(
        title: 'Desktop Task ${evt['status'] ?? 'Done'}',
        body: (evt['summary'] ?? 'Task finished.').toString(),
        level: evt['status'] == 'failed' ? 'error' : 'success',
      );
    } else if (type == 'error') {
      orbState = 'STOPPED';
      _pushAlert(
        title: 'Desktop Alert',
        body: (evt['message'] ?? 'An error occurred.').toString(),
        level: 'error',
      );
    } else if (type == 'disconnected') {
      orbState = 'IDLE';
    }
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    onboardingDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    notifyListeners();
  }

  Future<void> saveSettings({
    required String newProvider,
    required String newModel,
    String newApiKey = '',
    required String newLanguage,
    required String newOllamaUrl,
    required String newCustomUrl,
    required bool newVoiceReplies,
    required bool newConfirmations,
  }) async {
    provider = newProvider;
    model = newModel.trim();
    language = newLanguage;
    ollamaBaseUrl = newOllamaUrl.trim();
    customBaseUrl = newCustomUrl.trim();
    voiceRepliesEnabled = newVoiceReplies;
    requireConfirmations = newConfirmations;

    voice.ttsEnabled = voiceRepliesEnabled;
    voice.preferredLanguage = language;

    if (newApiKey.trim().isNotEmpty) {
      await vault.setSecret(SecureVault.providerKeySlot(provider), newApiKey.trim());
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('provider', provider);
    await prefs.setString('model', model);
    await prefs.setString('language', language);
    await prefs.setString('ollama_url', ollamaBaseUrl);
    await prefs.setString('custom_url', customBaseUrl);
    await prefs.setBool('voice_replies', voiceRepliesEnabled);
    await prefs.setBool('require_confirmations', requireConfirmations);

    providerConfigured = await llm.isConfigured(
      provider,
      ollamaUrl: ollamaBaseUrl,
      customUrl: customBaseUrl,
    );
    notifyListeners();
  }

  Future<void> removeApiKey(String targetProvider) async {
    await vault.deleteSecret(SecureVault.providerKeySlot(targetProvider));
    if (targetProvider == provider) {
      providerConfigured = await llm.isConfigured(
        provider,
        ollamaUrl: ollamaBaseUrl,
        customUrl: customBaseUrl,
      );
    }
    notifyListeners();
  }

  Future<void> startNewConversation({String mode = 'chat'}) async {
    final now = DateTime.now();
    final conv = Conversation(
      id: _uuid.v4(),
      title: 'New ${mode[0].toUpperCase()}${mode.substring(1)}',
      mode: mode,
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertConversation(conv);
    activeConversationId = conv.id;
    messages = [];
    conversations = await db.listConversations();
    notifyListeners();
  }

  Future<void> selectConversation(String id) async {
    activeConversationId = id;
    messages = await db.getMessages(id);
    notifyListeners();
  }

  Future<void> deleteConversation(String id) async {
    await db.deleteConversation(id);
    conversations = await db.listConversations();
    if (activeConversationId == id) {
      activeConversationId = conversations.isNotEmpty ? conversations.first.id : null;
      messages = activeConversationId != null ? await db.getMessages(activeConversationId!) : [];
    }
    notifyListeners();
  }

  Future<void> sendChatMessage(String text, {String badge = 'mobile'}) async {
    final clean = text.trim();
    if (clean.isEmpty || isBusy) return;

    if (activeConversationId == null) {
      await startNewConversation(mode: 'chat');
    }
    final convId = activeConversationId!;

    // Update conversation title on first message
    if (messages.isEmpty) {
      final title = clean.length > 44 ? '${clean.substring(0, 44)}…' : clean;
      final now = DateTime.now();
      await db.upsertConversation(
        Conversation(id: convId, title: title, mode: 'chat', createdAt: now, updatedAt: now),
      );
      conversations = await db.listConversations();
    }

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      conversationId: convId,
      role: 'user',
      content: clean,
      badge: badge,
      createdAt: DateTime.now(),
    );
    messages.add(userMsg);
    await db.addMessage(userMsg);

    isBusy = true;
    orbState = 'THINKING';
    notifyListeners();

    String replyText;
    String replyBadge = 'mobile';
    try {
      final history = messages
          .where((m) => m.role == 'user' || m.role == 'assistant')
          .take(messages.length)
          .toList();
      final trimmed = history.length > 10 ? history.sublist(history.length - 10) : history;

      MobileRouteDecision? decision;
      if (phoneControlEnabled && device.isSupported) {
        decision = MobileActionRouter.tryFastPath(clean, preferredLanguage: language);
        decision ??= await MobileActionRouter.routeWithLlm(
          llm: llm,
          provider: provider,
          model: model,
          userText: clean,
          history: trimmed.map((m) => {'role': m.role, 'content': m.content}).toList(),
          preferredLanguage: language,
          ollamaBaseUrl: ollamaBaseUrl,
          customBaseUrl: customBaseUrl,
        );
      }

      if (decision != null && decision.mode == 'device_action') {
        replyText = await MobileActionRouter.executeDeviceAction(device, decision);
        replyBadge = 'device';
      } else if (decision != null && decision.reply.isNotEmpty) {
        replyText = decision.reply;
      } else {
        replyText = await llm.chat(
          provider: provider,
          model: model,
          preferredLanguage: language,
          ollamaBaseUrl: ollamaBaseUrl,
          customBaseUrl: customBaseUrl,
          messages: trimmed.map((m) => {'role': m.role, 'content': m.content}).toList(),
        );
      }
    } catch (e) {
      replyText = e.toString();
      replyBadge = 'error';
    }

    final botMsg = ChatMessage(
      id: _uuid.v4(),
      conversationId: convId,
      role: 'assistant',
      content: replyText,
      badge: replyBadge,
      createdAt: DateTime.now(),
    );
    messages.add(botMsg);
    await db.addMessage(botMsg);

    isBusy = false;
    orbState = 'IDLE';
    notifyListeners();

    if (voiceRepliesEnabled && replyBadge != 'error') {
      unawaited(voice.speak(replyText));
    }
  }

  Future<DesktopHealth> pairDesktop(DesktopPairing target, {String token = ''}) async {
    pairing = target;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('desktop_host', target.host);
    await prefs.setInt('desktop_port', target.port);
    await prefs.setBool('desktop_tls', target.useTls);
    if (token.trim().isNotEmpty) {
      await vault.setSecret(SecureVault.desktopTokenSlot, token.trim());
    }
    final storedToken = await vault.getSecret(SecureVault.desktopTokenSlot);
    final health = await desktop.connect(target, token: storedToken);
    if (health.ok) {
      await _pushAlert(
        title: 'Desktop Connected',
        body: 'Paired securely with ${health.app} (${health.provider}:${health.model}).',
        level: 'success',
      );
    }
    notifyListeners();
    return health;
  }

  Future<void> disconnectDesktop() async {
    await desktop.disconnect();
    await _pushAlert(
      title: 'Desktop Disconnected',
      body: 'Closed remote session with ${pairing.host}.',
      level: 'info',
    );
    notifyListeners();
  }

  Future<TaskRecord> dispatchDesktopTask(String goal, {String agentMode = 'computer'}) async {
    final record = TaskRecord(
      id: _uuid.v4(),
      goal: goal,
      agentMode: agentMode,
      target: 'desktop',
      status: 'running',
      createdAt: DateTime.now(),
    );
    await db.upsertTask(record);
    tasks = await db.listTasks();
    orbState = 'ACTING';
    notifyListeners();

    try {
      final res = await desktop.submitTask(goal, agentMode: agentMode);
      final done = TaskRecord(
        id: (res['task_id'] ?? record.id).toString(),
        goal: goal,
        agentMode: agentMode,
        target: 'desktop',
        status: (res['status'] ?? 'completed').toString(),
        summary: (res['summary'] ?? '').toString(),
        createdAt: record.createdAt,
      );
      await db.upsertTask(done);
      tasks = await db.listTasks();
      orbState = 'IDLE';
      notifyListeners();
      return done;
    } catch (e) {
      final failed = TaskRecord(
        id: record.id,
        goal: goal,
        agentMode: agentMode,
        target: 'desktop',
        status: 'failed',
        summary: e.toString(),
        createdAt: record.createdAt,
      );
      await db.upsertTask(failed);
      tasks = await db.listTasks();
      orbState = 'IDLE';
      notifyListeners();
      return failed;
    }
  }

  Future<void> syncDesktopTasks() async {
    final remote = await desktop.fetchTasks(limit: 40);
    for (final t in remote) {
      await db.upsertTask(t);
    }
    tasks = await db.listTasks();
    notifyListeners();
  }

  Future<void> emergencyStop() async {
    orbState = 'STOPPED';
    await voice.stopSpeaking();
    await voice.stopListening();
    await desktop.emergencyStop();
    await _pushAlert(
      title: 'Emergency STOP Activated',
      body: 'Stopped active voice playback and signaled desktop to halt.',
      level: 'error',
    );
    notifyListeners();
  }

  Future<void> _pushAlert({
    required String title,
    required String body,
    String level = 'info',
  }) async {
    final item = AppNotificationItem(
      id: _uuid.v4(),
      title: title,
      body: body,
      level: level,
      createdAt: DateTime.now(),
    );
    await db.addNotification(item);
    alertItems = await db.listNotifications();
    unawaited(notifications.show(id: DateTime.now().millisecondsSinceEpoch % 100000, title: title, body: body));
  }

  Future<void> markAlertsRead() async {
    await db.markAllNotificationsRead();
    alertItems = await db.listNotifications();
    notifyListeners();
  }

  @override
  void dispose() {
    _desktopSub?.cancel();
    desktop.dispose();
    super.dispose();
  }
}
