import 'package:flutter/foundation.dart';
import 'package:hive_ce/hive.dart';

/// Monthly budget per category (same amount every month, no rollover), plus
/// the alerts already announced this month. Kept in a plain Hive box.
///
/// Reads are synchronous. Before [init] (or in tests without Hive) the
/// repository is simply empty and writes are ignored.
class BudgetRepository {
  static const boxName = 'budgets_box';
  static const _budgetPrefix = 'b:';
  static const _firedPrefix = 'f:';
  static const _alertsKey = 'cfg:alerts';

  Box? _box;

  /// Bumped on every change so screens can refresh.
  final ValueNotifier<int> revision = ValueNotifier(0);

  Future<void> init() async {
    _box = await Hive.openBox(boxName);
  }

  void _changed() => revision.value++;

  /// category id -> monthly budget in piasters.
  Map<String, int> getAll() {
    final box = _box;
    if (box == null) return {};
    return {
      for (final k in box.keys)
        if (k is String && k.startsWith(_budgetPrefix))
          k.substring(_budgetPrefix.length): box.get(k) as int,
    };
  }

  int? budgetOf(String categoryId) => getAll()[categoryId];

  /// Sets the budget; a non-positive amount removes it. Resets this
  /// category's announced alerts so the new limit can warn again.
  Future<void> setBudget(String categoryId, int cents) async {
    final box = _box;
    if (box == null) return;
    if (cents <= 0) return remove(categoryId);
    await box.put('$_budgetPrefix$categoryId', cents);
    await _clearFired(categoryId);
    _changed();
  }

  Future<void> remove(String categoryId) async {
    final box = _box;
    if (box == null) return;
    await box.delete('$_budgetPrefix$categoryId');
    await _clearFired(categoryId);
    _changed();
  }

  bool get alertsEnabled => (_box?.get(_alertsKey) as bool?) ?? true;

  Future<void> setAlertsEnabled(bool value) async {
    await _box?.put(_alertsKey, value);
    _changed();
  }

  // --- announced alerts (once per threshold per category per month) --------

  static String monthKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}';

  String _firedKey(String categoryId, DateTime now) =>
      '$_firedPrefix$categoryId|${monthKey(now)}';

  /// Highest threshold (0, 80 or 100) already announced this month.
  int firedThreshold(String categoryId, DateTime now) =>
      (_box?.get(_firedKey(categoryId, now)) as int?) ?? 0;

  /// Remembers [threshold] for this month and forgets older months.
  Future<void> markFired(String categoryId, DateTime now, int threshold) async {
    final box = _box;
    if (box == null) return;
    final current = monthKey(now);
    final stale = [
      for (final k in box.keys)
        if (k is String &&
            k.startsWith(_firedPrefix) &&
            !k.endsWith('|$current'))
          k,
    ];
    if (stale.isNotEmpty) await box.deleteAll(stale);
    await box.put(_firedKey(categoryId, now), threshold);
  }

  Future<void> _clearFired(String categoryId) async {
    final box = _box;
    if (box == null) return;
    final mine = [
      for (final k in box.keys)
        if (k is String && k.startsWith('$_firedPrefix$categoryId|')) k,
    ];
    if (mine.isNotEmpty) await box.deleteAll(mine);
  }

  // --- backup ---------------------------------------------------------------

  Map<String, dynamic> toJson() {
    final box = _box;
    final fired = <String, int>{};
    if (box != null) {
      for (final k in box.keys) {
        if (k is String && k.startsWith(_firedPrefix)) {
          fired[k.substring(_firedPrefix.length)] = box.get(k) as int;
        }
      }
    }
    return {
      'budgets': getAll(),
      'alertsEnabled': alertsEnabled,
      'fired': fired,
    };
  }

  /// Restores [json] (from [toJson]). With [replace] the current budgets are
  /// cleared first, also when [json] is null (a backup from before budgets).
  Future<void> restoreJson(Object? json, {bool replace = true}) async {
    final box = _box;
    if (box == null) return;
    final map = json is Map ? json : const {};
    final budgets = map['budgets'];
    final fired = map['fired'];
    if (replace) await box.clear();
    if (budgets is Map) {
      for (final e in budgets.entries) {
        final v = e.value;
        if (v is num && v > 0) {
          await box.put('$_budgetPrefix${e.key}', v.toInt());
        }
      }
    }
    if (fired is Map) {
      for (final e in fired.entries) {
        final v = e.value;
        if (v is num) await box.put('$_firedPrefix${e.key}', v.toInt());
      }
    }
    if (map['alertsEnabled'] is bool) {
      await box.put(_alertsKey, map['alertsEnabled']);
    }
    _changed();
  }
}
