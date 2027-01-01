import 'dart:async';

import '../core/utils/json_extractor.dart';
import 'android_device_service.dart';
import 'llm_service.dart';

/// Parsed action intent returned by MobileActionRouter.
class MobileRouteDecision {
  final String mode; // 'reply' | 'device_action'
  final String action;
  final Map<String, dynamic> args;
  final String reply;

  const MobileRouteDecision({
    required this.mode,
    this.action = '',
    this.args = const {},
    this.reply = '',
  });
}

/// Fast zero-latency regex + LLM intent router for Android phone control
/// (inspired by SKYPILOT AI Desktop v3.0 router.py).
class MobileActionRouter {
  static const String _routerPrompt = '''
You are SKYPILOT AI Mobile, a smart Android assistant. Decide if the user wants a direct reply OR a phone device action.
Return strictly valid JSON:

1. Direct answer (chat, greetings, Q&A, explanations, math, coding help):
{"mode": "reply", "reply": "Concise helpful reply in the user's EXACT language (English, Tamil, Hindi, Telugu, Malayalam, Kannada, etc.)."}

2. Native phone action (extract parameters in English):
{"mode": "device_action", "action": "<name>", "args": { ... }}

Available actions:
- open_app(name)               — open ANY installed app (WhatsApp, YouTube, Instagram, Chrome, Camera, Calculator, Spotify, Settings, Maps, Gmail, etc.)
- whatsapp_draft(phone, message) — open WhatsApp chat draft (user taps Send)
- dial_number(phone)           — open phone dialer
- sms_draft(phone, body)       — open SMS draft (user taps Send)
- email_draft(to, subject, body) — open email draft
- set_alarm(hour, minute, label) — 24h hour 0-23, minute 0-59
- set_timer(seconds, label)    — countdown timer
- open_maps(query)             — navigate or search location in Maps
- system_panel(panel)          — wifi | bluetooth | sound | display | battery | apps | accessibility | notifications | settings
- volume(action)               — up | down | mute | unmute
- flashlight(enabled)          — true | false
- battery()                    — check battery level and charging state
- screen_global(action)        — requires Accessibility: back | home | recents | notifications | quick_settings | screenshot | lock
- screen_scroll(direction)     — requires Accessibility: up | down
- screen_click(text)           — requires Accessibility: tap button/text on screen
- screen_type(text)            — requires Accessibility: type into focused field
- screen_read()                — requires Accessibility: read visible controls on screen

RULE: Never guess an action for greetings/questions — reply directly!
''';

  /// Fast deterministic match (works instantly, zero API latency).
  static MobileRouteDecision? tryFastPath(String input, {String preferredLanguage = 'auto'}) {
    final text = input.trim();
    if (text.isEmpty) return null;
    final low = text.toLowerCase();

    // Open any installed app ("open whatsapp", "launch instagram", "start youtube")
    final mOpen = RegExp(r'^(?:open|launch|start)\s+([a-zA-Z0-9 ._-]{2,32})$', caseSensitive: false)
        .firstMatch(text);
    if (mOpen != null) {
      final target = mOpen.group(1)!.trim();
      final tLow = target.toLowerCase();
      if (tLow == 'wifi settings' || tLow == 'wifi') {
        return const MobileRouteDecision(mode: 'device_action', action: 'system_panel', args: {'panel': 'wifi'});
      }
      if (tLow == 'bluetooth settings' || tLow == 'bluetooth') {
        return const MobileRouteDecision(mode: 'device_action', action: 'system_panel', args: {'panel': 'bluetooth'});
      }
      if (tLow == 'accessibility' || tLow == 'accessibility settings') {
        return const MobileRouteDecision(mode: 'device_action', action: 'system_panel', args: {'panel': 'accessibility'});
      }
      return MobileRouteDecision(mode: 'device_action', action: 'open_app', args: {'name': target});
    }

    // Flashlight
    if (RegExp(r'\b(flashlight|torch)\s+(on|turn on)\b|\bturn\s+on\s+(the\s+)?(flashlight|torch)\b').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'flashlight', args: {'enabled': true});
    }
    if (RegExp(r'\b(flashlight|torch)\s+(off|turn off)\b|\bturn\s+off\s+(the\s+)?(flashlight|torch)\b').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'flashlight', args: {'enabled': false});
    }

    // Volume
    if (RegExp(r'^(volume up|increase volume|louder|turn up volume)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'volume', args: {'action': 'up'});
    }
    if (RegExp(r'^(volume down|decrease volume|quieter|turn down volume)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'volume', args: {'action': 'down'});
    }
    if (RegExp(r'^(mute|mute volume|mute phone)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'volume', args: {'action': 'mute'});
    }
    if (RegExp(r'^(unmute|unmute phone)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'volume', args: {'action': 'unmute'});
    }

    // Battery
    if (RegExp(r'\b(battery|battery level|battery percentage|charge level)\b').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'battery');
    }

    // Alarm ("set alarm for 7:30 am", "set alarm 6 pm")
    final mAlarm = RegExp(r'set\s+(?:an\s+)?alarm\s+(?:for|at)\s+(\d{1,2})(?::(\d{2}))?\s*(am|pm)?', caseSensitive: false)
        .firstMatch(text);
    if (mAlarm != null) {
      var h = int.tryParse(mAlarm.group(1) ?? '7') ?? 7;
      final m = int.tryParse(mAlarm.group(2) ?? '0') ?? 0;
      final mer = (mAlarm.group(3) ?? '').toLowerCase();
      if (mer == 'pm' && h < 12) h += 12;
      if (mer == 'am' && h == 12) h = 0;
      return MobileRouteDecision(
        mode: 'device_action',
        action: 'set_alarm',
        args: {'hour': h, 'minute': m, 'label': 'SKYPILOT Alarm'},
      );
    }

    // Timer ("set timer for 5 minutes", "timer 30 seconds")
    final mTimer = RegExp(r'set\s+(?:a\s+)?timer\s+(?:for\s+)?(\d+)\s*(second|seconds|sec|minute|minutes|min|hour|hours|hr)', caseSensitive: false)
        .firstMatch(text);
    if (mTimer != null) {
      final amount = int.tryParse(mTimer.group(1) ?? '60') ?? 60;
      final unit = (mTimer.group(2) ?? 'seconds').toLowerCase();
      final mult = unit.startsWith('h') ? 3600 : (unit.startsWith('m') ? 60 : 1);
      return MobileRouteDecision(
        mode: 'device_action',
        action: 'set_timer',
        args: {'seconds': amount * mult, 'label': 'SKYPILOT Timer'},
      );
    }

    // Maps navigation
    final mMaps = RegExp(r'^(?:navigate to|directions to|take me to|find on maps)\s+(.+)$', caseSensitive: false)
        .firstMatch(text);
    if (mMaps != null) {
      return MobileRouteDecision(
        mode: 'device_action',
        action: 'open_maps',
        args: {'query': mMaps.group(1)!.trim()},
      );
    }

    // Level 2 Accessibility shortcuts
    if (RegExp(r'^(go home|home screen)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_global', args: {'action': 'home'});
    }
    if (RegExp(r'^(go back|press back|back)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_global', args: {'action': 'back'});
    }
    if (RegExp(r'^(take screenshot|screenshot|capture screen)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_global', args: {'action': 'screenshot'});
    }
    if (RegExp(r'^(show notifications|open notifications)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_global', args: {'action': 'notifications'});
    }
    if (RegExp(r'^(scroll down|swipe down)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_scroll', args: {'direction': 'down'});
    }
    if (RegExp(r'^(scroll up|swipe up)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_scroll', args: {'direction': 'up'});
    }
    if (RegExp(r'^(read screen|what is on my screen|whats on screen)$').hasMatch(low)) {
      return const MobileRouteDecision(mode: 'device_action', action: 'screen_read');
    }
    final mTap = RegExp(r'^(?:tap|click|press)\s+(.+)$', caseSensitive: false).firstMatch(text);
    if (mTap != null) {
      return MobileRouteDecision(
        mode: 'device_action',
        action: 'screen_click',
        args: {'text': mTap.group(1)!.trim()},
      );
    }
    final mType = RegExp(r'^(?:type)\s+(.+)$', caseSensitive: false).firstMatch(text);
    if (mType != null) {
      return MobileRouteDecision(
        mode: 'device_action',
        action: 'screen_type',
        args: {'text': mType.group(1)!.trim()},
      );
    }

    // Simple instant English greeting
    if (preferredLanguage == 'auto' || preferredLanguage.startsWith('en')) {
      if (RegExp(r'^(hi|hii+|hey+|hello+|yo|sup)[!?. ]*$', caseSensitive: false).hasMatch(text)) {
        return const MobileRouteDecision(
          mode: 'reply',
          reply:
              "Hey! I'm SKYPILOT AI. Ask me anything, or say 'open whatsapp', 'set alarm for 7 am', 'flashlight on', 'battery', or enable Accessibility for cross-app screen control!",
        );
      }
    }

    return null;
  }

  static Future<MobileRouteDecision> routeWithLlm({
    required LlmService llm,
    required String provider,
    required String model,
    required String userText,
    required List<Map<String, String>> history,
    required String preferredLanguage,
    required String ollamaBaseUrl,
    required String customBaseUrl,
  }) async {
    final messages = <Map<String, String>>[
      ...history,
      {'role': 'user', 'content': userText},
    ];
    final raw = await llm.chat(
      provider: provider,
      model: model,
      messages: messages,
      systemPrompt: _routerPrompt,
      preferredLanguage: preferredLanguage,
      ollamaBaseUrl: ollamaBaseUrl,
      customBaseUrl: customBaseUrl,
      temperature: 0.2,
    );
    try {
      final parsed = extractJsonObject(raw);
      final mode = (parsed['mode'] ?? 'reply').toString().toLowerCase();
      if (mode == 'device_action') {
        return MobileRouteDecision(
          mode: 'device_action',
          action: (parsed['action'] ?? '').toString(),
          args: parsed['args'] is Map ? Map<String, dynamic>.from(parsed['args'] as Map) : {},
        );
      }
      return MobileRouteDecision(
        mode: 'reply',
        reply: (parsed['reply'] ?? raw).toString().trim(),
      );
    } catch (_) {
      return MobileRouteDecision(mode: 'reply', reply: raw.trim());
    }
  }

  static Future<String> executeDeviceAction(
    AndroidDeviceService device,
    MobileRouteDecision decision,
  ) async {
    final a = decision.args;
    switch (decision.action) {
      case 'open_app':
        final r = await device.openApp((a['name'] ?? '').toString());
        return r.message;
      case 'whatsapp_draft':
        final r = await device.openWhatsAppChat(
          phone: (a['phone'] ?? '').toString(),
          message: (a['message'] ?? '').toString(),
        );
        return r.message;
      case 'dial_number':
        final r = await device.dialNumber((a['phone'] ?? '').toString());
        return r.message;
      case 'sms_draft':
        final r = await device.sendSmsDraft(
          phone: (a['phone'] ?? '').toString(),
          body: (a['body'] ?? '').toString(),
        );
        return r.message;
      case 'email_draft':
        final r = await device.sendEmailDraft(
          to: (a['to'] ?? '').toString(),
          subject: (a['subject'] ?? '').toString(),
          body: (a['body'] ?? '').toString(),
        );
        return r.message;
      case 'set_alarm':
        final r = await device.setAlarm(
          hour: (a['hour'] as num?)?.toInt() ?? 7,
          minute: (a['minute'] as num?)?.toInt() ?? 0,
          label: (a['label'] ?? 'SKYPILOT Alarm').toString(),
        );
        return r.message;
      case 'set_timer':
        final r = await device.setTimer(
          seconds: (a['seconds'] as num?)?.toInt() ?? 60,
          label: (a['label'] ?? 'SKYPILOT Timer').toString(),
        );
        return r.message;
      case 'open_maps':
        final r = await device.openMaps((a['query'] ?? '').toString());
        return r.message;
      case 'system_panel':
        final r = await device.openSystemPanel((a['panel'] ?? 'settings').toString());
        return r.message;
      case 'volume':
        final r = await device.adjustVolume((a['action'] ?? 'up').toString());
        return r.message;
      case 'flashlight':
        final r = await device.setFlashlight(a['enabled'] == true);
        return r.message;
      case 'battery':
        final info = await device.getBatteryInfo();
        if (info.level < 0) return 'Battery info is unavailable on this device.';
        return 'Battery is at ${info.level}%${info.charging ? ' (charging)' : ''}.';
      case 'screen_global':
        final enabled = await device.isAccessibilityEnabled();
        if (!enabled) {
          return 'To run "${a['action']}", enable SKYPILOT AI in Settings → Device Control → Enable Accessibility.';
        }
        final ok = await device.performGlobalAction((a['action'] ?? '').toString());
        return ok ? 'Executed "${a['action']}".' : 'Could not execute "${a['action']}" on this screen.';
      case 'screen_scroll':
        if (!await device.isAccessibilityEnabled()) {
          return 'Enable SKYPILOT AI Accessibility permission in Settings to scroll other apps.';
        }
        final ok = await device.scrollScreen((a['direction'] ?? 'down').toString());
        return ok ? 'Scrolled ${a['direction']}.' : 'Could not scroll right now.';
      case 'screen_click':
        if (!await device.isAccessibilityEnabled()) {
          return 'Enable SKYPILOT AI Accessibility permission in Settings to tap controls in other apps.';
        }
        final target = (a['text'] ?? '').toString();
        final ok = await device.clickTextOnScreen(target);
        return ok ? 'Tapped "$target".' : 'Could not find "$target" on the current screen.';
      case 'screen_type':
        if (!await device.isAccessibilityEnabled()) {
          return 'Enable SKYPILOT AI Accessibility permission in Settings to type into other apps.';
        }
        final txt = (a['text'] ?? '').toString();
        final ok = await device.typeIntoFocusedField(txt);
        return ok ? 'Typed text into the focused field.' : 'No editable non-password field is focused.';
      case 'screen_read':
        if (!await device.isAccessibilityEnabled()) {
          return 'Enable SKYPILOT AI Accessibility permission in Settings to read visible screen labels.';
        }
        final items = await device.readScreenElements();
        if (items.isEmpty) return 'No readable labels found on the current screen.';
        final preview = items.take(15).map((e) => '• ${e['label']}').join('\n');
        return 'Visible elements on screen:\n$preview';
      default:
        return 'Unsupported action: ${decision.action}';
    }
  }
}
