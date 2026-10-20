/// One recognised line of text with its box, in image pixels (origin
/// top-left, y down). Held in memory only; never logged.
class OcrLine {
  final String text;
  final double l, t, r, b;

  const OcrLine(this.text, this.l, this.t, this.r, this.b);

  double get h => b - t;
  double get cy => (t + b) / 2;
}
