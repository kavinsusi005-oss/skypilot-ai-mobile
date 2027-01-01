import 'dart:io';

import 'package:flutter/services.dart';

/// Dart bridge to native Android app launcher, intents, device controls,
/// and opt-in Accessibility Service (`MainActivity.kt` + `SkyPilotAccessibilityService.kt`).
class AndroidDeviceService {
  static const _channel = MethodChannel('ai.skypilot.mobile/device');

  bool get isSupported => Platform.isAndroid;

  Future<List<Map<String, String>>> listInstalledApps() async {
    if (!isSupported) return [];
    final raw = await _channel.invokeMethod<List<dynamic>>('listInstalledApps');
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((e) => {
              'label': (e['label'] ?? '').toString(),
              'package': (e['package'] ?? '').toString(),
            })
        .toList();
  }

  Future<({bool ok, String message})> openApp(String name) async {
    if (!isSupported) {
      return (ok: false, message: 'Cross-app launching is only supported on Android (iOS blocks it).');
    }
    return _invokeMap('openApp', {'name': name});
  }

  Future<({bool ok, String message})> openWhatsAppChat({
    String phone = '',
    String message = '',
  }) async {
    if (!isSupported) {
      return (ok: false, message: 'WhatsApp intent draft is Android-only here.');
    }
    return _invokeMap('openWhatsAppChat', {'phone': phone, 'message': message});
  }

  Future<({bool ok, String message})> dialNumber(String phone) async {
    if (!isSupported) return (ok: false, message: 'Dialer control requires Android.');
    return _invokeMap('dialNumber', {'phone': phone});
  }

  Future<({bool ok, String message})> sendSmsDraft({
    required String phone,
    required String body,
  }) async {
    if (!isSupported) return (ok: false, message: 'SMS draft requires Android.');
    return _invokeMap('sendSmsDraft', {'phone': phone, 'body': body});
  }

  Future<({bool ok, String message})> sendEmailDraft({
    required String to,
    String subject = '',
    String body = '',
  }) async {
    if (!isSupported) return (ok: false, message: 'Email draft requires Android.');
    return _invokeMap('sendEmailDraft', {'to': to, 'subject': subject, 'body': body});
  }

  Future<({bool ok, String message})> setAlarm({
    required int hour,
    required int minute,
    String label = 'SKYPILOT Alarm',
  }) async {
    if (!isSupported) return (ok: false, message: 'Setting alarms requires Android.');
    return _invokeMap('setAlarm', {'hour': hour, 'minute': minute, 'label': label});
  }

  Future<({bool ok, String message})> setTimer({
    required int seconds,
    String label = 'SKYPILOT Timer',
  }) async {
    if (!isSupported) return (ok: false, message: 'Setting timers requires Android.');
    return _invokeMap('setTimer', {'seconds': seconds, 'label': label});
  }

  Future<({bool ok, String message})> openMaps(String query) async {
    if (!isSupported) return (ok: false, message: 'Maps navigation requires Android.');
    return _invokeMap('openMaps', {'query': query});
  }

  Future<({bool ok, String message})> openSystemPanel(String panel) async {
    if (!isSupported) return (ok: false, message: 'System settings panels require Android.');
    return _invokeMap('openSystemPanel', {'panel': panel});
  }

  Future<({bool ok, String message})> adjustVolume(String action) async {
    if (!isSupported) return (ok: false, message: 'Volume control requires Android.');
    return _invokeMap('adjustVolume', {'action': action});
  }

  Future<({bool ok, String message})> setFlashlight(bool enabled) async {
    if (!isSupported) return (ok: false, message: 'Flashlight control requires Android.');
    return _invokeMap('setFlashlight', {'enabled': enabled});
  }

  Future<({int level, bool charging})> getBatteryInfo() async {
    if (!isSupported) return (level: -1, charging: false);
    final res = await _channel.invokeMethod<Map<dynamic, dynamic>>('getBatteryInfo');
    return (
      level: (res?['level'] as int?) ?? -1,
      charging: (res?['charging'] as bool?) ?? false,
    );
  }

  // --- Level 2: Opt-in Accessibility Service ---
  Future<bool> isAccessibilityEnabled() async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('isAccessibilityEnabled')) ?? false;
  }

  Future<void> openAccessibilitySettings() async {
    if (!isSupported) return;
    await _channel.invokeMethod<bool>('openAccessibilitySettings');
  }

  Future<bool> performGlobalAction(String action) async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('accessibilityPerformGlobal', {'action': action})) ?? false;
  }

  Future<bool> scrollScreen(String direction) async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('accessibilityScroll', {'direction': direction})) ?? false;
  }

  Future<List<Map<String, dynamic>>> readScreenElements() async {
    if (!isSupported) return [];
    final raw = await _channel.invokeMethod<List<dynamic>>('accessibilityGetScreenElements');
    if (raw == null) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<bool> clickTextOnScreen(String text) async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('accessibilityClickText', {'text': text})) ?? false;
  }

  Future<bool> typeIntoFocusedField(String text) async {
    if (!isSupported) return false;
    return (await _channel.invokeMethod<bool>('accessibilityTypeText', {'text': text})) ?? false;
  }

  Future<({bool ok, String message})> _invokeMap(String method, Map<String, dynamic> args) async {
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(method, args);
      return (
        ok: (raw?['ok'] as bool?) ?? false,
        message: (raw?['message'] ?? 'Done.').toString(),
      );
    } on PlatformException catch (e) {
      return (ok: false, message: e.message ?? 'Device action failed.');
    }
  }
}
