import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/shared/data/services/data_cleanup_service.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';

/// Frees space: pick an age, pick what to delete, see the counts, confirm.
class DataCleanupScreen extends StatefulWidget {
  const DataCleanupScreen({super.key});

  @override
  State<DataCleanupScreen> createState() => _DataCleanupScreenState();
}

class _DataCleanupScreenState extends State<DataCleanupScreen> {
  final _service = locator<DataCleanupService>();

  static const _periods = {6: "٦ شهور", 12: "سنة", 24: "سنتين", 36: "٣ سنين"};
  int _months = 12;

  bool _transactions = false;
  bool _reminders = false;
  bool _backups = false;
  bool _cache = true;

  CleanupPreview? _preview;
  bool _busy = false;

  DateTime get _cutoff {
    final now = DateTime.now();
    return DateTime(now.year, now.month - _months, now.day);
  }

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final p = await _service.preview(_cutoff);
    if (mounted) setState(() => _preview = p);
  }

  bool get _anySelected =>
      (_transactions && (_preview?.transactions ?? 0) > 0) ||
      (_reminders && (_preview?.reminderEntries ?? 0) > 0) ||
      (_backups && (_preview?.backups ?? 0) > 0) ||
      (_cache && (_preview?.cacheBytes ?? 0) > 0);

  Future<void> _clean() async {
    final deletesRecords = _transactions || _reminders;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("تنظيف البيانات"),
        content: Text(
          deletesRecords
              ? "البيانات اللي اخترتها هتتمسح. أرصدة حساباتك مش هتتغير، "
                    "وهنحفظ نسخة احتياطية قبل المسح تقدر ترجع لها من شاشة النسخ الاحتياطي."
              : "الملفات اللي اخترتها هتتمسح.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("إلغاء"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text("امسح", style: TextStyle(color: appColors.error)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await _service.run(
        cutoff: _cutoff,
        transactions: _transactions,
        reminders: _reminders,
        backups: _backups,
        cache: _cache,
      );
      if (!mounted) return;
      if (_transactions) {
        context.read<AccountsBloc>().add(LoadAccounts());
        context.read<TransactionsBloc>().add(const LoadTransactions());
      }
      if (_reminders) context.read<ReminderCubit>().load();
      _snack("تم التنظيف", appColors.success);
    } catch (e) {
      if (mounted) _snack("حدث خطأ: $e", appColors.error);
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  void _snack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  String _size(int bytes) => bytes < 1024 * 1024
      ? "${(bytes / 1024).toStringAsFixed(1)} ك.ب"
      : "${(bytes / (1024 * 1024)).toStringAsFixed(1)} م.ب";

  @override
  Widget build(BuildContext context) {
    final p = _preview;
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(title: const Text("تنظيف البيانات")),
      body: p == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              children: [
                const DefaultsSectionHeader("امسح اللي أقدم من"),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in _periods.entries)
                      ChoiceChip(
                        label: Text(e.value),
                        selected: _months == e.key,
                        onSelected: _busy
                            ? null
                            : (_) {
                                setState(() => _months = e.key);
                                _refresh();
                              },
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                const DefaultsSectionHeader("هتمسح إيه"),
                const SizedBox(height: 12),
                DefaultsSettingsCard(
                  children: [
                    _Option(
                      icon: Icons.receipt_long_outlined,
                      title: "المعاملات القديمة",
                      subtitle:
                          "${p.transactions} معاملة صرف ودخل وتحويل. "
                          "الأرصدة مش هتتغير، والقروض والجمعيات والادخار مش بتتمسح.",
                      value: _transactions,
                      onChanged: (v) => setState(() => _transactions = v),
                    ),
                    const DefaultsDivider(),
                    _Option(
                      icon: Icons.notifications_none_rounded,
                      title: "سجل التذكيرات",
                      subtitle:
                          "${p.reminderEntries} سجل قديم وتذكيرات خلصت. "
                          "آخر مرة اتعمل فيها كل تذكير بتفضل.",
                      value: _reminders,
                      onChanged: (v) => setState(() => _reminders = v),
                    ),
                    const DefaultsDivider(),
                    _Option(
                      icon: Icons.inventory_2_outlined,
                      title: "النسخ الاحتياطية القديمة",
                      subtitle:
                          "${p.backups} نسخة (${_size(p.backupsBytes)}). "
                          "أحدث نسخة بتفضل دايماً.",
                      value: _backups,
                      onChanged: (v) => setState(() => _backups = v),
                    ),
                    const DefaultsDivider(),
                    _Option(
                      icon: Icons.cleaning_services_outlined,
                      title: "الملفات المؤقتة (Cache)",
                      subtitle:
                          "${_size(p.cacheBytes)} ملفات تصدير ومشاركة مؤقتة.",
                      value: _cache,
                      onChanged: (v) => setState(() => _cache = v),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_transactions || _reminders)
                  Text(
                    "هنحفظ نسخة احتياطية قبل المسح عشان تقدر ترجع لها.",
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: appColors.error,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                    ),
                    onPressed: _busy || !_anySelected ? null : _clean,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.delete_sweep_outlined),
                    label: const Text("نظّف دلوقتي"),
                  ),
                ),
              ],
            ),
    );
  }
}

class _Option extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _Option({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      secondary: Icon(icon, color: appColors.primary),
      title: Text(
        title,
        style: TextStyles.font14BlackBold.copyWith(
          color: appColors.textPrimary,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          subtitle,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
