/// Rough master-password strength: [score] 0 (bad) to 4 (strong).
class PasswordStrength {
  final int score;
  final String hint;

  final int length;

  const PasswordStrength(this.score, this.hint, [this.length = 0]);

  /// The only hard rule (the user's choice); [score] is advice.
  static const minLength = 6;

  bool get isAcceptable => length >= minLength;

  static const _common = [
    'password',
    'passw0rd',
    'qwerty',
    'qwertyuiop',
    'asdfgh',
    'letmein',
    'welcome',
    'admin',
    'iloveyou',
    'monkey',
    'dragon',
    'abc123',
    '123456',
    '123456789',
    '12345678',
    '111111',
    '000000',
    'مصر',
    'محمد',
    'احمد',
  ];
  static const _rows = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm', '0123456789'];

  static PasswordStrength evaluate(String password) {
    final p = password.trim();
    final lower = p.toLowerCase();
    if (p.length < minLength) {
      return PasswordStrength(0, 'لازم $minLength حروف على الأقل', p.length);
    }
    if (p.length < 8) {
      return PasswordStrength(1, 'ضعيف، ولو طوّلته يبقى أأمن', p.length);
    }
    if (_common.any(
      (c) => lower == c || (lower.contains(c) && p.length < 14),
    )) {
      return PasswordStrength(0, 'باسورد شائع وسهل التخمين', p.length);
    }

    final words = p.split(RegExp(r'\s+')).where((w) => w.length >= 2).length;
    final passphrase = words >= 4 && p.length >= 14;

    var score = p.length < 10
        ? 1
        : (p.length < 12 ? 2 : (p.length < 16 ? 3 : 4));
    if (passphrase) score = score < 3 ? 3 : (p.length >= 20 ? 4 : score);

    final classes = [
      RegExp(r'[a-z]'),
      RegExp(r'[A-Z]'),
      RegExp(r'[0-9٠-٩]'),
      RegExp(r'[؀-ۿ]'),
      RegExp(r'[^\w\s؀-ۿ]'),
    ].where((r) => r.hasMatch(p)).length;

    String? problem;
    if (RegExp(r'(.)\1{2,}').hasMatch(p) ||
        p.runes.toSet().length < p.length / 3) {
      score--;
      problem = 'فيه حروف متكررة';
    }
    if (_hasSequence(lower)) {
      score--;
      problem ??= 'فيه تسلسل سهل (123 أو abc)';
    }
    if (classes == 1 && !passphrase) {
      score--;
      problem ??= 'نوّع بين حروف وأرقام ورموز';
    }

    score = score.clamp(0, 4);
    if (score >= 3 && problem == null) {
      return PasswordStrength(score, score == 4 ? 'قوي جداً' : 'قوي', p.length);
    }
    return PasswordStrength(
      score,
      problem ??
          (p.length < 12
              ? 'زوّدها لـ 12 حرف أو استخدم 4 كلمات'
              : 'ممكن تكون أقوى'),
      p.length,
    );
  }

  /// A run of 4+ ascending/descending characters, or 4+ keyboard-row chars.
  static bool _hasSequence(String s) {
    final r = s.runes.toList();
    var run = 1, dir = 0;
    for (var i = 1; i < r.length; i++) {
      final d = r[i] - r[i - 1];
      if ((d == 1 || d == -1) && (dir == 0 || d == dir)) {
        run++;
        dir = d;
        if (run >= 4) return true;
      } else {
        run = (d == 1 || d == -1) ? 2 : 1;
        dir = (d == 1 || d == -1) ? d : 0;
      }
    }
    for (final row in _rows) {
      for (var i = 0; i + 4 <= row.length; i++) {
        final seg = row.substring(i, i + 4);
        if (s.contains(seg) || s.contains(seg.split('').reversed.join())) {
          return true;
        }
      }
    }
    return false;
  }
}
