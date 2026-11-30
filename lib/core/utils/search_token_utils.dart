/// Search token generation for Firestore prefix-based search.
///
/// Firestore doesn't support full-text search, so we generate
/// searchable tokens from names and store them as arrays.
class SearchTokenUtils {
  SearchTokenUtils._();

  /// Generate search tokens from a text string.
  ///
  /// Creates normalized lowercase prefix tokens for Firestore array-contains queries.
  /// Example: "Blue Cotton Shirt" generates:
  /// ["blue", "cotton", "shirt", "blue cotton", "blue cotton shirt",
  ///  "b", "bl", "blu", "c", "co", "cot", "s", "sh", "shi"]
  static List<String> generateTokens(
    String text, {
    int minPrefixLength = 1,
    int maxTokens = 30,
  }) {
    if (text.trim().isEmpty) return [];

    final normalized = _normalize(text);
    final words = normalized.split(RegExp(r'\s+'));
    final tokens = <String>{};

    // Add full words
    for (final word in words) {
      if (word.isNotEmpty) {
        tokens.add(word);
      }
    }

    // Add word prefixes (min 1 char)
    for (final word in words) {
      for (int i = minPrefixLength; i <= word.length && i <= 6; i++) {
        tokens.add(word.substring(0, i));
      }
    }

    // Add multi-word combinations (up to 3 words)
    for (int i = 0; i < words.length; i++) {
      String combined = words[i];
      for (int j = i + 1; j < words.length && j < i + 3; j++) {
        combined += ' ${words[j]}';
        tokens.add(combined);
      }
    }

    // Cap at maxTokens to keep document size manageable
    final result = tokens.toList();
    if (result.length > maxTokens) {
      // Prioritize: full words first, then longer prefixes
      result.sort((a, b) {
        if (a.contains(' ') != b.contains(' ')) {
          return a.contains(' ') ? 1 : -1;
        }
        return b.length.compareTo(a.length);
      });
      return result.sublist(0, maxTokens);
    }

    return result;
  }

  /// Normalize text for search: lowercase, strip special chars.
  static String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(
          RegExp(r'[^\w\s\u0980-\u09FF]'),
          '',
        ) // Keep alphanumeric, space, and Bangla
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Generate a nameLower field for prefix range queries.
  static String generateNameLower(String name) {
    return name.toLowerCase().trim();
  }

  /// Build a Firestore prefix range query bounds.
  /// Returns [start, end] for .where('nameLower', isGreaterThanOrEqualTo: start, isLessThan: end)
  static (String, String) prefixQueryBounds(String prefix) {
    final normalized = prefix.toLowerCase().trim();
    if (normalized.isEmpty) return ('', '\uf8ff');
    return (normalized, '$normalized\uf8ff');
  }
}
