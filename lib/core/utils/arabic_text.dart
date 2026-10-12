/// Arabic text helpers shared by the voice features.
abstract final class ArabicText {
  static final _tashkeel = RegExp(r'[ً-ٰٟـ]');
  static final _spaces = RegExp(r'\s+');
  static final _punctuation = RegExp(r'[،؟?!.,:;"«»()\[\]]');

  /// Removes diacritics/tatweel and unifies alef, yaa and taa-marbuta
  /// variants so spoken and typed text compare equal.
  static String normalize(String text) {
    return text
        .replaceAll(_tashkeel, '')
        .replaceAll('إ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .toLowerCase();
  }

  /// Converts Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩) to Western digits.
  static String westernDigits(String input) {
    const digits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var result = input;
    for (int i = 0; i < digits.length; i++) {
      result = result.replaceAll(digits[i], '$i');
    }
    return result;
  }

  /// [normalize] plus punctuation removal and single spaces.
  static String clean(String text) => normalize(
    text,
  ).replaceAll(_punctuation, ' ').replaceAll(_spaces, ' ').trim();

  /// Drops a leading definite article ("ال", "بال", "وال", "لل") from [word].
  static String stripArticle(String word) {
    for (final p in const ['وال', 'بال', 'فال', 'كال']) {
      if (word.startsWith(p) && word.length > p.length + 1) {
        return word.substring(p.length);
      }
    }
    if (word.startsWith('لل') && word.length > 3) return word.substring(2);
    if (word.startsWith('ال') && word.length > 3) return word.substring(2);
    return word;
  }

  /// Comparable key: cleaned words with the article stripped.
  static String key(String text) => clean(
    text,
  ).split(' ').where((w) => w.isNotEmpty).map(stripArticle).join(' ');

  /// Levenshtein distance, for tolerating small speech-recognition typos.
  static int distance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = List<int>.filled(b.length + 1, 0);
      cur[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = cur[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        cur[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      prev = cur;
    }
    return prev[b.length];
  }
}
