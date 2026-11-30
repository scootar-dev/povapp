import '../data/faq_repository.dart';

class FaqMatch {
  final FaqItem? item;
  final double score;

  const FaqMatch(this.item, this.score);

  bool get found => item != null && score >= 1.5;
}

class FaqMatcher {
  static String normalize(String text) {
    final lowered = text.toLowerCase();
    final cleaned = lowered.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Set<String> tokens(String text) => normalize(text)
      .split(' ')
      .where((token) => token.length > 2)
      .toSet();

  static FaqMatch match(String input) {
    final normalizedInput = normalize(input);
    final inputTokens = tokens(input);
    if (normalizedInput.isEmpty) return const FaqMatch(null, 0);

    FaqItem? best;
    var bestScore = 0.0;

    for (final faq in FaqRepository.items) {
      var score = 0.0;
      for (final keyword in faq.keywords) {
        final normalizedKeyword = normalize(keyword);
        if (normalizedKeyword.isEmpty) continue;
        if (normalizedKeyword.contains(' ')) {
          if (normalizedInput.contains(normalizedKeyword)) score += 3;
          continue;
        }
        if (inputTokens.contains(normalizedKeyword)) {
          score += 2;
        } else if (inputTokens.any((token) =>
            token.startsWith(normalizedKeyword) ||
            normalizedKeyword.startsWith(token))) {
          score += 0.5;
        }
      }

      final questionTokens = tokens(faq.question);
      for (final token in inputTokens) {
        if (questionTokens.contains(token)) score += 0.5;
      }

      if (score > bestScore) {
        bestScore = score;
        best = faq;
      }
    }

    if (bestScore < 1.5) return FaqMatch(null, bestScore);
    return FaqMatch(best, bestScore);
  }

  static String answer(String input) {
    final result = match(input);
    return result.item?.answer ?? FaqRepository.fallback;
  }
}
