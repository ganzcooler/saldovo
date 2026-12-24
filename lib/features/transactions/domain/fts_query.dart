final RegExp _tokenPattern = RegExp(r'[\p{L}\p{N}]+', unicode: true);

const Set<String> _ftsOperators = <String>{'and', 'or', 'not', 'near'};

/// Builds a safe FTS5 MATCH expression from raw user input.
///
/// Input is tokenized into Unicode letters/digits, operator words and
/// punctuation are discarded, tokens become lower-case barewords with a `*`
/// prefix, and tokens are joined with `AND`. Returns `null` when the input is
/// too short or has no usable terms, so callers can skip filtering.
String? buildFtsMatchQuery(String input) {
  final Iterable<RegExpMatch> matches = _tokenPattern.allMatches(input.trim());
  final List<String> tokens = <String>[];
  for (final RegExpMatch match in matches) {
    final String token = match.group(0)!.toLowerCase();
    if (_ftsOperators.contains(token)) {
      continue;
    }
    tokens.add(token);
  }
  if (tokens.isEmpty) {
    return null;
  }
  final String cleaned = tokens.join();
  if (cleaned.length < 2) {
    return null;
  }
  return tokens.map((String token) => '$token*').join(' AND ');
}
