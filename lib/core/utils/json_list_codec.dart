import 'dart:convert';

class JsonListCodec {
  const JsonListCodec._();

  static List<String> decode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    } catch (_) {
      // Fallback to empty list for malformed JSON
    }
    return const [];
  }

  static String encode(Iterable<String> items) {
    final cleaned = items
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return jsonEncode(cleaned);
  }
}
