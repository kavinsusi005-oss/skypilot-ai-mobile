import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/app_constants.dart';
import '../core/security/secure_vault.dart';

class LlmException implements Exception {
  final String message;
  const LlmException(this.message);
  @override
  String toString() => message;
}

/// Multi-provider BYOK LLM client mirroring SKYPILOT AI Desktop:
/// Gemini, OpenRouter (with free-tier fallback pool), OpenAI, Anthropic, Custom, Ollama.
class LlmService {
  final SecureVault vault;
  final http.Client _client;
  final Duration timeout;

  LlmService({
    required this.vault,
    http.Client? client,
    this.timeout = const Duration(seconds: 45),
  }) : _client = client ?? http.Client();

  Future<bool> isConfigured(String provider, {String ollamaUrl = '', String customUrl = ''}) async {
    if (provider == 'ollama') return ollamaUrl.trim().isNotEmpty;
    if (provider == 'custom') return customUrl.trim().isNotEmpty;
    return vault.hasSecret(SecureVault.providerKeySlot(provider));
  }

  Future<String> chat({
    required String provider,
    required String model,
    required List<Map<String, String>> messages,
    String systemPrompt = AppConstants.systemPrompt,
    String preferredLanguage = 'auto',
    String ollamaBaseUrl = 'http://localhost:11434',
    String customBaseUrl = '',
    double temperature = 0.4,
    int maxTokens = 1536,
  }) async {
    var effectiveSystem = systemPrompt;
    if (preferredLanguage != 'auto' && preferredLanguage.isNotEmpty) {
      effectiveSystem += '\n\nPreferred Reply Language: $preferredLanguage. Reply in this language.';
    }

    switch (provider) {
      case 'gemini':
        final key = await vault.getSecret(SecureVault.providerKeySlot('gemini'));
        if (key.isEmpty) {
          throw const LlmException('Gemini API key not configured. Add it in Settings.');
        }
        return _callGemini(key, model, messages, effectiveSystem, temperature, maxTokens);

      case 'openrouter':
        final key = await vault.getSecret(SecureVault.providerKeySlot('openrouter'));
        if (key.isEmpty) {
          throw const LlmException('OpenRouter API key not configured. Add it in Settings.');
        }
        return _callOpenRouterPool(key, model, messages, effectiveSystem, temperature, maxTokens);

      case 'openai':
        final key = await vault.getSecret(SecureVault.providerKeySlot('openai'));
        if (key.isEmpty) {
          throw const LlmException('OpenAI API key not configured. Add it in Settings.');
        }
        return _callOpenAiCompat(
          baseUrl: 'https://api.openai.com/v1',
          apiKey: key,
          model: model,
          messages: messages,
          systemPrompt: effectiveSystem,
          temperature: temperature,
          maxTokens: maxTokens,
        );

      case 'custom':
        if (customBaseUrl.trim().isEmpty) {
          throw const LlmException('Custom API Base URL is empty. Configure it in Settings.');
        }
        final key = await vault.getSecret(SecureVault.providerKeySlot('custom'));
        return _callOpenAiCompat(
          baseUrl: customBaseUrl.trim().replaceAll(RegExp(r'/$'), ''),
          apiKey: key,
          model: model,
          messages: messages,
          systemPrompt: effectiveSystem,
          temperature: temperature,
          maxTokens: maxTokens,
        );

      case 'anthropic':
        final key = await vault.getSecret(SecureVault.providerKeySlot('anthropic'));
        if (key.isEmpty) {
          throw const LlmException('Anthropic API key not configured. Add it in Settings.');
        }
        return _callAnthropic(key, model, messages, effectiveSystem, temperature, maxTokens);

      case 'ollama':
        return _callOllama(ollamaBaseUrl, model, messages, effectiveSystem, temperature);

      default:
        throw LlmException('Unsupported AI provider: $provider');
    }
  }

  Future<({bool ok, String message})> testConnection({
    required String provider,
    required String model,
    String ollamaBaseUrl = '',
    String customBaseUrl = '',
  }) async {
    try {
      final reply = await chat(
        provider: provider,
        model: model,
        messages: [
          {'role': 'user', 'content': 'Reply with exactly: OK'}
        ],
        ollamaBaseUrl: ollamaBaseUrl,
        customBaseUrl: customBaseUrl,
        temperature: 0.0,
        maxTokens: 20,
      );
      return (ok: true, message: 'Connected to $provider ($model): ${reply.trim()}');
    } catch (e) {
      return (ok: false, message: e.toString());
    }
  }

  Future<String> _callGemini(
    String apiKey,
    String model,
    List<Map<String, String>> messages,
    String systemPrompt,
    double temperature,
    int maxTokens,
  ) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${Uri.encodeQueryComponent(apiKey)}',
    );
    final contents = messages
        .map((m) => {
              'role': m['role'] == 'assistant' ? 'model' : 'user',
              'parts': [
                {'text': m['content'] ?? ''}
              ],
            })
        .toList();

    final body = {
      'contents': contents,
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt}
        ]
      },
      'generationConfig': {
        'temperature': temperature,
        'maxOutputTokens': maxTokens,
      },
    };

    final resp = await _client
        .post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body))
        .timeout(timeout);
    if (resp.statusCode >= 400) {
      throw LlmException('Gemini API error ${resp.statusCode}: ${_clip(resp.body)}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final candidates = (data['candidates'] as List?) ?? [];
    if (candidates.isEmpty) throw const LlmException('Gemini returned no candidates.');
    final parts = ((candidates.first['content'] as Map?)?['parts'] as List?) ?? [];
    final text = parts.map((p) => (p['text'] ?? '').toString()).join().trim();
    if (text.isEmpty) throw const LlmException('Gemini returned an empty response.');
    return text;
  }

  Future<String> _callOpenRouterPool(
    String apiKey,
    String primaryModel,
    List<Map<String, String>> messages,
    String systemPrompt,
    double temperature,
    int maxTokens,
  ) async {
    final pool = <String>[
      if (primaryModel.trim().isNotEmpty) primaryModel.trim(),
      ...AppConstants.defaultModels['openrouter'] ?? [],
    ].toSet().toList();

    var lastError = '';
    for (final candidate in pool) {
      try {
        return await _callOpenAiCompat(
          baseUrl: 'https://openrouter.ai/api/v1',
          apiKey: apiKey,
          model: candidate,
          messages: messages,
          systemPrompt: systemPrompt,
          temperature: temperature,
          maxTokens: maxTokens,
        );
      } catch (e) {
        lastError = e.toString();
      }
    }
    throw LlmException('All OpenRouter fallback models failed. Last error: $lastError');
  }

  Future<String> _callOpenAiCompat({
    required String baseUrl,
    required String apiKey,
    required String model,
    required List<Map<String, String>> messages,
    required String systemPrompt,
    required double temperature,
    required int maxTokens,
  }) async {
    final uri = Uri.parse('$baseUrl/chat/completions');
    final payloadMessages = <Map<String, String>>[
      if (systemPrompt.isNotEmpty) {'role': 'system', 'content': systemPrompt},
      ...messages,
    ];
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (apiKey.isNotEmpty) headers['Authorization'] = 'Bearer $apiKey';

    final resp = await _client
        .post(
          uri,
          headers: headers,
          body: jsonEncode({
            'model': model,
            'messages': payloadMessages,
            'temperature': temperature,
            'max_tokens': maxTokens,
          }),
        )
        .timeout(timeout);
    if (resp.statusCode >= 400) {
      throw LlmException('API error ${resp.statusCode}: ${_clip(resp.body)}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final content = (((data['choices'] as List?)?.first as Map?)?['message'] as Map?)?['content'];
    if (content == null || content.toString().trim().isEmpty) {
      throw const LlmException('Provider returned an empty response.');
    }
    return content.toString().trim();
  }

  Future<String> _callAnthropic(
    String apiKey,
    String model,
    List<Map<String, String>> messages,
    String systemPrompt,
    double temperature,
    int maxTokens,
  ) async {
    final uri = Uri.parse('https://api.anthropic.com/v1/messages');
    final resp = await _client
        .post(
          uri,
          headers: {
            'x-api-key': apiKey,
            'anthropic-version': '2023-06-01',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'max_tokens': maxTokens,
            'temperature': temperature,
            'system': systemPrompt,
            'messages': messages
                .map((m) => {
                      'role': m['role'] == 'assistant' ? 'assistant' : 'user',
                      'content': m['content'] ?? '',
                    })
                .toList(),
          }),
        )
        .timeout(timeout);
    if (resp.statusCode >= 400) {
      throw LlmException('Anthropic error ${resp.statusCode}: ${_clip(resp.body)}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final blocks = (data['content'] as List?) ?? [];
    return blocks
        .where((b) => b is Map && b['type'] == 'text')
        .map((b) => (b['text'] ?? '').toString())
        .join()
        .trim();
  }

  Future<String> _callOllama(
    String baseUrl,
    String model,
    List<Map<String, String>> messages,
    String systemPrompt,
    double temperature,
  ) async {
    final clean = baseUrl.trim().replaceAll(RegExp(r'/$'), '');
    final uri = Uri.parse('$clean/api/chat');
    final resp = await _client
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': model,
            'stream': false,
            'options': {'temperature': temperature},
            'messages': [
              {'role': 'system', 'content': systemPrompt},
              ...messages,
            ],
          }),
        )
        .timeout(timeout);
    if (resp.statusCode >= 400) {
      throw LlmException('Ollama error ${resp.statusCode}: ${_clip(resp.body)}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    return (((data['message'] as Map?)?['content']) ?? '').toString().trim();
  }

  String _clip(String s) => s.length > 260 ? '${s.substring(0, 260)}…' : s;
}
