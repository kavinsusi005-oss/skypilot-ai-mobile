/// Unicode script detector matching SKYPILOT AI Desktop multilingual voice/reply rules.
class LanguageDetector {
  static final List<MapEntry<String, RegExp>> _scripts = [
    MapEntry('ta-IN', RegExp(r'[\u0B80-\u0BFF]')), // Tamil
    MapEntry('te-IN', RegExp(r'[\u0C00-\u0C7F]')), // Telugu
    MapEntry('kn-IN', RegExp(r'[\u0C80-\u0CFF]')), // Kannada
    MapEntry('ml-IN', RegExp(r'[\u0D00-\u0D7F]')), // Malayalam
    MapEntry('bn-IN', RegExp(r'[\u0980-\u09FF]')), // Bengali
    MapEntry('gu-IN', RegExp(r'[\u0A80-\u0AFF]')), // Gujarati
    MapEntry('pa-IN', RegExp(r'[\u0A00-\u0A7F]')), // Punjabi / Gurmukhi
    MapEntry('hi-IN', RegExp(r'[\u0900-\u097F]')), // Devanagari (Hindi / Marathi)
    MapEntry('ur-IN', RegExp(r'[\u0600-\u06FF]')), // Urdu / Arabic script
  ];

  static String detect(String text, {String preferred = 'auto'}) {
    final pref = preferred.trim();
    if (pref.isNotEmpty && pref != 'auto') return pref;

    var bestLang = 'en-IN';
    var bestCount = 0;
    for (final entry in _scripts) {
      final count = entry.value.allMatches(text).length;
      if (count > bestCount) {
        bestCount = count;
        bestLang = entry.key;
      }
    }
    return bestLang;
  }

  static String cleanForSpeech(String text) {
    var out = text.replaceAll(RegExp(r'```[\s\S]*?```'), ' code block omitted. ');
    out = out.replaceAll(RegExp(r'https?://\S+'), ' link ');
    out = out.replaceAll(RegExp(r'[*_`#>•|]'), ' ');
    out = out.replaceAll(RegExp(r'\s+'), ' ').trim();
    return out.length > 600 ? out.substring(0, 600) : out;
  }
}
