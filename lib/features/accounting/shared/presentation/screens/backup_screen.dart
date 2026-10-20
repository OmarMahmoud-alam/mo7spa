import 'package:flutter/material.dart';
import 'package:mo7spa/features/goals/presentation/blocs/goal_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/blocs/categories_bloc.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/shared/data/services/backup_service.dart';
import 'package:mo7spa/features/accounting/shared/presentation/widgets/defaults_common_widgets.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

/// Backups: automatic on-device copies, manual copy, share, and restore.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _service = locator<BackupService>();
  List<LocalBackup> _backups = [];
  bool _autoEnabled = true;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final auto = await _service.isAutoBackupEnabled();
    final list = await _service.listLocalBackups();
    if (!mounted) return;
    setState(() {
      _autoEnabled = auto;
      _backups = list;
      _loading = false;
    });
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _snack(success, appColors.success);
    } on FormatException catch (e) {
      if (mounted) _snack(e.message, appColors.error);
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

  /// Reloads every screen's data after the stores were replaced.
  void _reloadApp() {
    context.read<AccountsBloc>().add(LoadAccounts());
    context.read<TransactionsBloc>().add(const LoadTransactions());
    context.read<CategoriesBloc>().add(const LoadCategories());
    context.read<PeopleCubit>().load();
    final reminders = context.read<ReminderCubit>()..load();
    reminders.rescheduleAll();
    context.read<StashCubit>().load();
    final goals = context.read<GoalCubit>()..load();
    goals.rescheduleAll();
  }

  Future<bool> _confirmRestore(String what) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("استعادة نسخة احتياطية"),
        content: Text(
          "سيتم استبدال كل بياناتك الحالية بـ$what.\n"
          "قبل الاستبدال بنحفظ نسخة من بياناتك الحالية عشان تقدر ترجع لها.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("إلغاء"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text("استعادة", style: TextStyle(color: appColors.error)),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _restoreFromList(LocalBackup b) async {
    if (!await _confirmRestore("هذه النسخة")) return;
    await _run(() async {
      await _service.restoreFromFile(b.file);
      _reloadApp();
    }, "تمت استعادة النسخة الاحتياطية");
  }

  Future<void> _restoreFromPicker() async {
    if (!await _confirmRestore("النسخة التي ستختارها")) return;
    setState(() => _busy = true);
    try {
      final done = await _service.restoreBackup();
      if (!mounted) return;
      if (done) {
        _reloadApp();
        _snack("تمت استعادة النسخة الاحتياطية", appColors.success);
      }
    } on FormatException catch (e) {
      if (mounted) _snack(e.message, appColors.error);
    } catch (e) {
      if (mounted) _snack("حدث خطأ: $e", appColors.error);
    } finally {
      if (mounted) setState(() => _busy = false);
      await _refresh();
    }
  }

  Future<void> _delete(LocalBackup b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("حذف النسخة"),
        content: const Text("هل تريد حذف هذه النسخة من الجهاز؟"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("إلغاء"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text("حذف", style: TextStyle(color: appColors.error)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.deleteLocalBackup(b.file);
    await _refresh();
  }

  String _kindLabel(String kind) => switch (kind) {
    'auto' => "تلقائية",
    'pre-restore' => "قبل الاستعادة",
    'pre-cleanup' => "قبل التنظيف",
    _ => "يدوية",
  };

  Color _kindColor(String kind) => switch (kind) {
    'auto' => appColors.primary,
    'pre-restore' || 'pre-cleanup' => appColors.orange,
    _ => appColors.blue,
  };

  String _size(int bytes) => bytes < 1024 * 1024
      ? "${(bytes / 1024).toStringAsFixed(1)} ك.ب"
      : "${(bytes / 1024 / 1024).toStringAsFixed(1)} م.ب";

  @override
  Widget build(BuildContext context) {
    final lastAuto = _backups.where((b) => b.kind == 'auto').firstOrNull;
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          "النسخ الاحتياطي",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: appColors.primary))
          : Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    DefaultsSettingsCard(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              _icon(Icons.autorenew_rounded, appColors.primary),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "نسخ احتياطي تلقائي",
                                      style: TextStyles.font14BlackBold
                                          .copyWith(
                                            color: appColors.textPrimary,
                                          ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      !_autoEnabled
                                          ? "متوقف"
                                          : lastAuto == null
                                          ? "يومياً — لم تُنشأ نسخة بعد"
                                          : "يومياً — آخر نسخة ${DateFormat('dd MMM, hh:mm a', 'ar').format(lastAuto.modified)}",
                                      style: TextStyles.font12BlackLight
                                          .copyWith(
                                            color: appColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _autoEnabled,
                                activeColor: appColors.primary,
                                onChanged: (v) async {
                                  await _service.setAutoBackupEnabled(v);
                                  if (v) await _service.autoBackupIfDue();
                                  await _refresh();
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _action(
                            Icons.save_alt_rounded,
                            "نسخة الآن",
                            appColors.success,
                            () => _run(
                              () async => _service.saveLocalBackup(),
                              "تم حفظ نسخة على الجهاز",
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _action(
                            Icons.ios_share_rounded,
                            "تصدير",
                            appColors.primary,
                            () => _run(
                              _service.exportData,
                              "تم تصدير النسخة الاحتياطية",
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _action(
                            Icons.file_open_outlined,
                            "من ملف",
                            appColors.blue,
                            _restoreFromPicker,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "النسخ المحفوظة على الجهاز",
                      style: TextStyles.font16BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "بتتحفظ آخر ٧ نسخ تلقائية. لحماية أكبر صدّر نسخة واحفظها خارج الجهاز.",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_backups.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text(
                            "لا توجد نسخ محفوظة بعد",
                            style: TextStyles.font14BlackMedium.copyWith(
                              color: appColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    for (final b in _backups) _backupTile(b),
                  ],
                ),
                if (_busy)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black26,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: appColors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _icon(IconData icon, Color color) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Icon(icon, color: color, size: 22),
  );

  Widget _action(IconData icon, String label, Color color, VoidCallback onTap) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: _busy ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyles.font12BlackBold.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _backupTile(LocalBackup b) {
    final color = _kindColor(b.kind);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: appColors.border),
      ),
      child: Row(
        children: [
          _icon(Icons.history_rounded, color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateFormat('dd MMM yyyy - hh:mm a', 'ar').format(b.modified),
                  style: TextStyles.font14BlackBold.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _kindLabel(b.kind),
                        style: TextStyles.font12BlackBold.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _size(b.sizeBytes),
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => _restoreFromList(b),
            child: const Text("استعادة"),
          ),
          IconButton(
            tooltip: "حذف",
            icon: Icon(Icons.delete_outline, color: appColors.error),
            onPressed: _busy ? null : () => _delete(b),
          ),
        ],
      ),
    );
  }
}
