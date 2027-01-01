import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../core/utils/language_detector.dart';

/// Multilingual push-to-talk STT + interruptible TTS service.
class VoiceService {
  final SpeechToText _stt = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _sttInitialized = false;
  bool _isListening = false;
  bool ttsEnabled = true;
  String preferredLanguage = 'auto';

  bool get isListening => _isListening;

  Future<bool> initSpeech() async {
    if (_sttInitialized) return true;
    _sttInitialized = await _stt.initialize();
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    return _sttInitialized;
  }

  Future<void> startListening({
    required void Function(String words, bool isFinal) onResult,
  }) async {
    final ready = await initSpeech();
    if (!ready) {
      throw StateError('Microphone or speech recognition permission was denied.');
    }
    await stopSpeaking();
    _isListening = true;
    final locale = preferredLanguage == 'auto' ? null : preferredLanguage;
    await _stt.listen(
      localeId: locale,
      listenOptions: SpeechListenOptions(partialResults: true),
      onResult: (res) {
        onResult(res.recognizedWords, res.finalResult);
        if (res.finalResult) {
          _isListening = false;
        }
      },
    );
  }

  Future<void> stopListening() async {
    _isListening = false;
    if (_stt.isListening) {
      await _stt.stop();
    }
  }

  Future<void> speak(String text, {String? language}) async {
    if (!ttsEnabled) return;
    final clean = LanguageDetector.cleanForSpeech(text);
    if (clean.isEmpty) return;
    final lang = LanguageDetector.detect(text, preferred: language ?? preferredLanguage);
    try {
      await _tts.stop();
      await _tts.setLanguage(lang);
      await _tts.speak(clean);
    } catch (_) {
      // Fall back to default device voice if regional language pack is missing
      try {
        await _tts.setLanguage('en-IN');
        await _tts.speak(clean);
      } catch (_) {}
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
