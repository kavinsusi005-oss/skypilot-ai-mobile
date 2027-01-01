import 'package:flutter_test/flutter_test.dart';
import 'package:skypilot_ai_mobile/core/security/permission_guard.dart';
import 'package:skypilot_ai_mobile/core/security/secure_vault.dart';
import 'package:skypilot_ai_mobile/core/utils/json_extractor.dart';
import 'package:skypilot_ai_mobile/core/utils/language_detector.dart';

void main() {
  group('LanguageDetector', () {
    test('detects English and regional Indian scripts', () {
      expect(LanguageDetector.detect('Hello SKYPILOT AI'), 'en-IN');
      expect(LanguageDetector.detect('வணக்கம்! நீங்கள் யார்?'), 'ta-IN');
      expect(LanguageDetector.detect('नमस्ते! आप कौन हैं?'), 'hi-IN');
      expect(LanguageDetector.detect('నమస్కారం!'), 'te-IN');
      expect(LanguageDetector.detect('നമസ്കാരം!'), 'ml-IN');
      expect(LanguageDetector.detect('ನಮಸ್ಕಾರ!'), 'kn-IN');
      expect(LanguageDetector.detect('Hello', preferred: 'ta-IN'), 'ta-IN');
    });

    test('cleans markdown and links before speech', () {
      final cleaned = LanguageDetector.cleanForSpeech('**Hi** check https://example.com ```print(1)```');
      expect(cleaned.contains('**'), isFalse);
      expect(cleaned.contains('https://'), isFalse);
      expect(cleaned.contains('code block omitted'), isTrue);
    });
  });

  group('PermissionGuard', () {
    test('blocks destructive commands and flags risky operations', () {
      expect(PermissionGuard.assessDesktopCommand('format C:').blocked, isTrue);
      expect(PermissionGuard.assessDesktopCommand('bypass mfa').blocked, isTrue);
      expect(PermissionGuard.assessDesktopCommand('delete old files').requiresConfirmation, isTrue);
      expect(PermissionGuard.assessDesktopCommand('send whatsapp message to Sam').requiresConfirmation, isTrue);
      expect(PermissionGuard.assessDesktopCommand('open notepad').blocked, isFalse);
    });

    test('validates safe http/https URLs only', () {
      expect(PermissionGuard.normalizeSafeWebUrl('flutter.dev')?.scheme, 'https');
      expect(PermissionGuard.normalizeSafeWebUrl('http://localhost:8080')?.scheme, 'http');
      expect(PermissionGuard.normalizeSafeWebUrl('javascript:alert(1)'), isNull);
      expect(PermissionGuard.normalizeSafeWebUrl('file:///etc/passwd'), isNull);
    });
  });

  group('Helpers', () {
    test('masks secrets cleanly', () {
      expect(SecureVault.mask(''), 'Not configured');
      expect(SecureVault.mask('sk-1234567890abcdef'), 'sk-1••••••••cdef');
    });

    test('extracts JSON from markdown fences', () {
      final parsed = extractJsonObject('```json\n{"mode":"reply","reply":"hi"}\n```');
      expect(parsed['mode'], 'reply');
      expect(parsed['reply'], 'hi');
    });
  });
}
