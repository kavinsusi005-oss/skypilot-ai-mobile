/// Shared ecosystem constants matching SKYPILOT AI Desktop.
class AppConstants {
  static const String appName = 'SKYPILOT AI';
  static const String appSubtitle = 'Mobile Agent Core';
  static const String version = '1.0.0';

  static const String defaultProvider = String.fromEnvironment(
    'DEFAULT_PROVIDER',
    defaultValue: 'gemini',
  );
  static const String defaultModel = String.fromEnvironment(
    'DEFAULT_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );
  static const String defaultDesktopHost = String.fromEnvironment(
    'DESKTOP_DEFAULT_HOST',
    defaultValue: '10.179.37.249',
  );
  static const int defaultDesktopPort = 8765;

  /// Supported AI providers (zero hardcoded keys; BYOK stored in Keystore/Keychain).
  static const List<String> providers = [
    'gemini',
    'openrouter',
    'openai',
    'anthropic',
    'custom',
    'ollama',
  ];

  static const Map<String, String> providerLabels = {
    'gemini': 'Google Gemini',
    'openrouter': 'OpenRouter (Free Pool)',
    'openai': 'OpenAI',
    'anthropic': 'Anthropic Claude',
    'custom': 'Custom OpenAI-Compatible',
    'ollama': 'Ollama (LAN Local)',
  };

  static const Map<String, String> providerKeyUrls = {
    'gemini': 'https://aistudio.google.com/apikey',
    'openrouter': 'https://openrouter.ai/keys',
    'openai': 'https://platform.openai.com/api-keys',
    'anthropic': 'https://console.anthropic.com/settings/keys',
    'custom': 'https://console.groq.com/keys',
  };

  static const Map<String, List<String>> defaultModels = {
    'gemini': [
      'gemini-3.5-flash-lite',
      'gemini-3.5-flash',
      'gemini-flash-latest',
      'gemini-3.1-flash-lite',
    ],
    'openrouter': [
      'google/gemma-4-31b-it:free',
      'google/gemma-4-26b-a4b-it:free',
      'nvidia/nemotron-3.5-super-vl:free',
      'nvidia/nemotron-3.5-lightning:free',
      'nvidia/nemotron-3-ultra-550b-a55b:free',
      'scaledown/toolcall:free',
    ],
    'openai': ['gpt-4o-mini', 'gpt-4o', 'gpt-4.1-mini', 'gpt-4.1'],
    'anthropic': [
      'claude-sonnet-4-20250514',
      'claude-3-5-sonnet-latest',
      'claude-3-5-haiku-latest',
    ],
    'custom': ['llama-3.3-70b-versatile', 'default'],
    'ollama': ['llama3.2-vision', 'llama3.2:latest', 'qwen2.5-vl', 'llava'],
  };

  /// Multilingual English + regional Indian languages matching Desktop v3.0.
  static const List<MapEntry<String, String>> languages = [
    MapEntry('auto', 'Auto Detect'),
    MapEntry('en-IN', 'English (IN)'),
    MapEntry('en-US', 'English (US)'),
    MapEntry('ta-IN', 'தமிழ் (Tamil)'),
    MapEntry('hi-IN', 'हिन्दी (Hindi)'),
    MapEntry('te-IN', 'తెలుగు (Telugu)'),
    MapEntry('ml-IN', 'മലയാളം (Malayalam)'),
    MapEntry('kn-IN', 'ಕನ್ನಡ (Kannada)'),
    MapEntry('bn-IN', 'বাংলা (Bengali)'),
    MapEntry('mr-IN', 'मराठी (Marathi)'),
    MapEntry('gu-IN', 'ગુજરાતી (Gujarati)'),
    MapEntry('pa-IN', 'ਪੰਜਾਬੀ (Punjabi)'),
    MapEntry('ur-IN', 'اردو (Urdu)'),
  ];

  static const String systemPrompt = '''
You are SKYPILOT AI Mobile, a sharp, futuristic, helpful AI assistant in the SKYPILOT AI ecosystem.
- Be clear, concise, and practical.
- LANGUAGE RULE: Always reply in the EXACT same language the user writes/speaks (English, Tamil, Hindi, Telugu, Malayalam, Kannada, Bengali, Marathi, Gujarati, Punjabi, Urdu, Tanglish, Hinglish, etc.). If a Preferred Reply Language is provided, ALWAYS reply in that language using its native script.
- HONESTY RULE: Clearly distinguish mobile-native capabilities (chat, Q&A, code generation/explanation, web links, voice) from desktop-only actions (mouse/keyboard control, local files, launching Windows apps, Playwright automation), which require a paired SKYPILOT AI Desktop connection.
- SECURITY RULE: Never bypass passwords, MFA, or access controls. Never ask users to share secrets publicly.
''';
}
