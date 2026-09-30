enum AnalysisFilterAction { apply, reset, pickCustomRange }

/// What the user chose in the filter sheet.
class AnalysisFilterResult {
  final AnalysisFilterAction action;
  final String? accountId;
  final String? categoryId;

  const AnalysisFilterResult(this.action, {this.accountId, this.categoryId});
}
