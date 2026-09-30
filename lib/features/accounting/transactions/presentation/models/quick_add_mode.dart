/// The mode the quick-add screen was opened in.
enum QuickAddMode {
  /// Pay-only mode: only allows adding pay transactions.
  payOnly,

  /// General mode: allows toggling between pay and gain.
  general,

  /// Voice mode: opens with the mic immediately listening.
  voice,
}
