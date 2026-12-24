/// Forgiving exercise-name search: "single leg" finds "Single-Leg Deadlift".
///
/// The same rule as the backend's `services/exercise_search.py` (keep the two
/// in step):
///
/// * Both sides are normalised: accents stripped, lowercased, and every run of
///   non-alphanumeric characters (hyphens, apostrophes, punctuation) becomes
///   one space.
/// * Every word of the query must match some word of the name -- either as a
///   substring, or within one typo for words of four or more letters.
/// * A query with its spaces removed also matches a name with its spaces
///   removed, so "singleleg" finds "Single Leg".
library;

const _accents = {
  'à': 'a',
  'á': 'a',
  'â': 'a',
  'ä': 'a',
  'ã': 'a',
  'å': 'a',
  'è': 'e',
  'é': 'e',
  'ê': 'e',
  'ë': 'e',
  'ì': 'i',
  'í': 'i',
  'î': 'i',
  'ï': 'i',
  'ò': 'o',
  'ó': 'o',
  'ô': 'o',
  'ö': 'o',
  'õ': 'o',
  'ø': 'o',
  'ù': 'u',
  'ú': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
  'ß': 'ss',
};

final _nonAlnum = RegExp('[^a-z0-9]+');
const _typoMinLength = 4;

/// Lowercase, accents folded to plain letters, punctuation turned into single
/// spaces, and trimmed.
String normalizeForSearch(String text) {
  final buffer = StringBuffer();
  for (final rune in text.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    buffer.write(_accents[ch] ?? ch);
  }
  return buffer.toString().replaceAll(_nonAlnum, ' ').trim();
}

/// Whether one edit (an insertion, deletion or substitution) turns [a] into [b].
bool _withinOneEdit(String a, String b) {
  if ((a.length - b.length).abs() > 1) return false;
  if (a.length == b.length) {
    var differences = 0;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) differences++;
    }
    return differences <= 1;
  }
  final shorter = a.length < b.length ? a : b;
  final longer = a.length < b.length ? b : a;
  for (var i = 0; i < longer.length; i++) {
    if (longer.substring(0, i) + longer.substring(i + 1) == shorter) return true;
  }
  return false;
}

bool _wordMatches(String queryWord, String haystack, List<String> nameWords) {
  if (haystack.contains(queryWord)) return true;
  if (queryWord.length < _typoMinLength) return false;
  return nameWords.any((word) => _withinOneEdit(queryWord, word));
}

/// Whether the exercise called [name] answers the search [query].
bool exerciseMatchesSearch(String name, String query) {
  final needle = normalizeForSearch(query);
  if (needle.isEmpty) return true;
  final haystack = normalizeForSearch(name);
  if (haystack.replaceAll(' ', '').contains(needle.replaceAll(' ', ''))) return true;
  final nameWords = haystack.split(' ');
  return needle.split(' ').every((word) => _wordMatches(word, haystack, nameWords));
}
