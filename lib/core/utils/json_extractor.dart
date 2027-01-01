import 'dart:convert';

/// Extracts a JSON object from LLM text, handling markdown code fences.
Map<String, dynamic> extractJsonObject(String raw) {
  final text = raw.trim();
  if (text.isEmpty) {
    throw const FormatException('Empty LLM response; expected JSON object.');
  }

  try {
    final decoded = jsonDecode(text);
    if (decoded is Map<String, dynamic>) return decoded;
  } catch (_) {}

  final fence = RegExp(r'```(?:json)?\s*(\{[\s\S]*?\})\s*```').firstMatch(text);
  if (fence != null) {
    final decoded = jsonDecode(fence.group(1)!);
    if (decoded is Map<String, dynamic>) return decoded;
  }

  final start = text.indexOf('{');
  final end = text.lastIndexOf('}');
  if (start != -1 && end > start) {
    final decoded = jsonDecode(text.substring(start, end + 1));
    if (decoded is Map<String, dynamic>) return decoded;
  }

  throw FormatException('Could not extract valid JSON object from: ${text.length > 180 ? text.substring(0, 180) : text}');
}
