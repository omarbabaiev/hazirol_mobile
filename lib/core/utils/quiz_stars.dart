/// Maps quiz score percent to a 1–5 star rating.
abstract final class QuizStars {
  static const max = 5;

  /// Score → stars:
  /// &lt;40 → 1, 40–59 → 2, 60–79 → 3, 80–99 → 4, 100 → 5.
  static int fromScore(int percent) {
    final p = percent.clamp(0, 100);
    if (p >= 100) return 5;
    if (p >= 80) return 4;
    if (p >= 60) return 3;
    if (p >= 40) return 2;
    return 1;
  }
}
