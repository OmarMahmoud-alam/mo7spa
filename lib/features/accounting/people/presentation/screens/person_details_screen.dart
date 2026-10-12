import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/link_loans_sheet.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/net_loans_sheet.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_form_dialog.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_header_card.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_loan_details_sheet.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_loan_tile.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';
import 'package:mo7spa/features/reminders/presentation/blocs/reminder_cubit.dart';
import 'package:mo7spa/features/reminders/presentation/widgets/person_reminders_section.dart';

/// One person's loans in both directions and the net balance.
class PersonDetailsScreen extends StatefulWidget {
  final String personId;

  const PersonDetailsScreen({super.key, required this.personId});

  @override
  State<PersonDetailsScreen> createState() => _PersonDetailsScreenState();
}

class _PersonDetailsScreenState extends State<PersonDetailsScreen> {
  String get personId => widget.personId;
  final Set<String> _selected = {};
  bool get _selecting => _selected.isNotEmpty;

  void _toggle(String id) => setState(() {
    _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
  });

  /// Nets / merges [ids] (open loans of this person) after a preview.
  Future<void> _netLoans(
    BuildContext context,
    Iterable<String> ids,
    List<TransactionModel> all,
    PersonModel person,
  ) async {
    final chosen = all.where((t) => ids.contains(t.id)).toList();
    final preview = previewNetting(chosen, all);
    if (chosen.length < 2 || (preview.offset == 0 && !preview.willMerge)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("اختر قرضين على الأقل للدمج")),
      );
      return;
    }
    final title = await showNetLoansSheet(
      context,
      preview: preview,
      initialTitle: "قرض ${person.name}",
    );
    if (title == null || !context.mounted) return;
    context.read<TransactionsBloc>().add(
      NetLoans(loanIds: chosen.map((l) => l.id).toList(), title: title),
    );
    setState(_selected.clear);
  }

  void _openForm(BuildContext context, TransactionType type) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            TransactionFormScreen(initialType: type, initialPersonId: personId),
      ),
    );
  }

  Future<void> _linkExisting(
    BuildContext context,
    List<TransactionModel> all,
  ) async {
    final unlinked = all
        .where((t) => isLoanType(t.type) && t.personId == null)
        .toList();
    if (unlinked.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("لا توجد قروض غير مرتبطة بشخص")),
      );
      return;
    }
    final picked = await showLinkLoansSheet(context, unlinked, all);
    if (picked == null || picked.isEmpty || !context.mounted) return;
    context.read<TransactionsBloc>().add(
      AssignLoansToPerson(loanIds: picked, personId: personId),
    );
  }

  Future<void> _delete(BuildContext context, PersonModel person) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "حذف الشخص",
          style: TextStyles.font16BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        content: Text(
          "سيتم حذف '${person.name}'. القروض المرتبطة به ستبقى لكن بدون شخص، وتذكيراته هتتمسح.",
          style: TextStyles.font14BlackMedium.copyWith(
            color: appColors.textSecondary,
          ),
        ),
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
    if (ok != true || !context.mounted) return;
    final people = context.read<PeopleCubit>();
    final txBloc = context.read<TransactionsBloc>();
    final reminders = context.read<ReminderCubit>();
    Navigator.pop(context);
    for (final r in reminders.forPerson(person.id)) {
      await reminders.delete(r.id);
    }
    await people.delete(person.id);
    txBloc.add(const LoadTransactions());
  }

  @override
  Widget build(BuildContext context) {
    final person = context.select<PeopleCubit, PersonModel?>(
      (c) => c.byId(personId),
    );
    if (person == null) return const Scaffold();

    return BlocBuilder<TransactionsBloc, TransactionsState>(
      builder: (context, txState) {
        final all = txState is TransactionsLoaded
            ? txState.transactions
            : <TransactionModel>[];
        final summary = personLoanSummary(personId, all);
        final open = summary.loans
            .where((l) => calculateRemaining(l, all) > 0)
            .toList();
        final settled = summary.loans
            .where((l) => calculateRemaining(l, all) <= 0)
            .toList();

        return Scaffold(
          backgroundColor: appColors.scaffoldBackground,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            centerTitle: true,
            leading: _selecting
                ? IconButton(
                    icon: Icon(Icons.close, color: appColors.textPrimary),
                    onPressed: () => setState(_selected.clear),
                  )
                : null,
            title: Text(
              _selecting ? "${_selected.length} محدد" : "تفاصيل الشخص",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            actions: _selecting
                ? [
                    IconButton(
                      tooltip: "تحديد الكل",
                      icon: Icon(Icons.select_all, color: appColors.primary),
                      onPressed: () => setState(
                        () => _selected
                          ..clear()
                          ..addAll(open.map((l) => l.id)),
                      ),
                    ),
                    IconButton(
                      tooltip: "دمج",
                      icon: Icon(
                        Icons.merge_type_rounded,
                        color: appColors.primary,
                      ),
                      onPressed: _selected.length >= 2
                          ? () => _netLoans(context, _selected, all, person)
                          : null,
                    ),
                    const SizedBox(width: 8),
                  ]
                : [
                    PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_horiz,
                        color: appColors.textPrimary,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      onSelected: (v) {
                        if (v == 'edit') {
                          showPersonFormDialog(context, person: person);
                        }
                        if (v == 'link') _linkExisting(context, all);
                        if (v == 'delete') _delete(context, person);
                      },
                      itemBuilder: (_) => [
                        _menuItem('edit', Icons.edit_outlined, "تعديل"),
                        _menuItem(
                          'link',
                          Icons.link_rounded,
                          "ربط قروض موجودة",
                        ),
                        _menuItem(
                          'delete',
                          Icons.delete_outline,
                          "حذف",
                          color: appColors.error,
                        ),
                      ],
                    ),
                  ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              PersonHeaderCard(person: person, summary: summary),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.arrow_upward_rounded,
                      label: "أعطيته قرض",
                      color: appColors.success,
                      onTap: () => _openForm(context, TransactionType.giveLoan),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _ActionButton(
                      icon: Icons.arrow_downward_rounded,
                      label: "أخذت منه قرض",
                      color: appColors.error,
                      onTap: () => _openForm(context, TransactionType.getLoan),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              PersonRemindersSection(personId: personId),
              const SizedBox(height: 16),
              if (summary.loans.isEmpty)
                _EmptyLoans()
              else ...[
                if (open.isNotEmpty) ...[
                  _SectionTitle(
                    "قروض مفتوحة",
                    open.length,
                    trailing: open.length >= 2 && !_selecting
                        ? TextButton.icon(
                            icon: const Icon(
                              Icons.merge_type_rounded,
                              size: 18,
                            ),
                            label: const Text("دمج الكل"),
                            onPressed: () => _netLoans(
                              context,
                              open.map((l) => l.id),
                              all,
                              person,
                            ),
                          )
                        : null,
                  ),
                  for (final loan in open)
                    PersonLoanTile(
                      loan: loan,
                      remaining: calculateRemaining(loan, all),
                      selectionMode: _selecting,
                      selected: _selected.contains(loan.id),
                      onLongPress: () => _toggle(loan.id),
                      onTap: () => _selecting
                          ? _toggle(loan.id)
                          : showPersonLoanDetails(context, loan.id),
                    ),
                ],
                if (settled.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _SectionTitle("قروض مسددة", settled.length),
                  for (final loan in settled)
                    PersonLoanTile(
                      loan: loan,
                      remaining: calculateRemaining(loan, all),
                      onTap: () => showPersonLoanDetails(context, loan.id),
                    ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    Color? color,
  }) {
    final c = color ?? appColors.textPrimary;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 20, color: c),
          const SizedBox(width: 10),
          Text(label, style: TextStyles.font14BlackMedium.copyWith(color: c)),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyles.font14BlackBold.copyWith(color: color),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final int count;
  final Widget? trailing;

  const _SectionTitle(this.title, this.count, {this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyles.font16BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: appColors.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              "$count",
              style: TextStyles.font12BlackBold.copyWith(
                color: appColors.primary,
              ),
            ),
          ),
          if (trailing != null) ...[const Spacer(), trailing!],
        ],
      ),
    );
  }
}

class _EmptyLoans extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.handshake_outlined,
            size: 56,
            color: appColors.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 12),
          Text(
            "لا توجد قروض مع هذا الشخص",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "ابدأ بإضافة قرض من الأزرار بالأعلى",
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
