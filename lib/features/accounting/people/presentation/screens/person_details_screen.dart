import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_balance_text.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_form_dialog.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_picker_field.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';

/// One person's loans in both directions and the net balance.
class PersonDetailsScreen extends StatelessWidget {
  final String personId;

  const PersonDetailsScreen({super.key, required this.personId});

  void _openForm(BuildContext context, TransactionType type, {String? loanId}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          initialType: type,
          initialLoanId: loanId,
          initialPersonId: personId,
        ),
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
    final picked = await showDialog<List<String>>(
      context: context,
      builder: (_) => _LinkLoansDialog(loans: unlinked, all: all),
    );
    if (picked == null || picked.isEmpty || !context.mounted) return;
    context.read<TransactionsBloc>().add(
      AssignLoansToPerson(loanIds: picked, personId: personId),
    );
  }

  Future<void> _delete(BuildContext context, PersonModel person) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("حذف الشخص"),
        content: Text(
          "سيتم حذف '${person.name}'. القروض المرتبطة به ستبقى لكن بدون شخص.",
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
    Navigator.pop(context);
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

        return Scaffold(
          backgroundColor: appColors.scaffoldBackground,
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            centerTitle: true,
            title: Text(
              person.name,
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            actions: [
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit')
                    showPersonFormDialog(context, person: person);
                  if (v == 'link') _linkExisting(context, all);
                  if (v == 'delete') _delete(context, person);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text("تعديل")),
                  PopupMenuItem(value: 'link', child: Text("ربط قروض موجودة")),
                  PopupMenuItem(value: 'delete', child: Text("حذف")),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SummaryCard(summary: summary, phone: person.phone),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(
                        Icons.arrow_upward_rounded,
                        color: appColors.success,
                      ),
                      label: const Text("أعطيته قرض"),
                      onPressed: () =>
                          _openForm(context, TransactionType.giveLoan),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: Icon(
                        Icons.arrow_downward_rounded,
                        color: appColors.error,
                      ),
                      label: const Text("أخذت منه قرض"),
                      onPressed: () =>
                          _openForm(context, TransactionType.getLoan),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                "القروض",
                style: TextStyles.font16BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              if (summary.loans.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    "لا توجد قروض مع هذا الشخص",
                    textAlign: TextAlign.center,
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                ),
              for (final loan in summary.loans)
                _LoanRow(
                  loan: loan,
                  onChangePerson: () async {
                    final r = await showPersonPicker(context, loan.personId);
                    if (r == null || !context.mounted) return;
                    context.read<TransactionsBloc>().add(
                      AssignLoansToPerson(
                        loanIds: [loan.id],
                        personId: r.person?.id,
                      ),
                    );
                  },
                  remaining: calculateRemaining(loan, all),
                  onPay: () => _openForm(
                    context,
                    loan.type == TransactionType.giveLoan
                        ? TransactionType.collectLoan
                        : TransactionType.repayLoan,
                    loanId: loan.id,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final PersonLoanSummary summary;
  final String? phone;

  const _SummaryCard({required this.summary, this.phone});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          PersonBalanceText(
            net: summary.net,
            style: TextStyles.font18BlackBold,
          ),
          if (phone != null) ...[
            const SizedBox(height: 4),
            Text(
              phone!,
              style: TextStyles.font12BlackLight.copyWith(
                color: appColors.textSecondary,
              ),
            ),
          ],
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: _amount("عليه لك", summary.owedToMe, appColors.success),
              ),
              Expanded(
                child: _amount("ليه عندك", summary.iOwe, appColors.error),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _amount(String label, int cents, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          MoneyFormat.decimal(cents / 100),
          style: TextStyles.font16BlackBold.copyWith(color: color),
        ),
      ],
    );
  }
}

class _LoanRow extends StatelessWidget {
  final TransactionModel loan;
  final int remaining;
  final VoidCallback onPay;
  final VoidCallback onChangePerson;

  const _LoanRow({
    required this.loan,
    required this.onChangePerson,
    required this.remaining,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final isGiven = loan.type == TransactionType.giveLoan;
    final color = isGiven ? appColors.success : appColors.error;
    final settled = remaining <= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onLongPress: onChangePerson,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                isGiven
                    ? Icons.arrow_upward_rounded
                    : Icons.arrow_downward_rounded,
                color: color,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (loan.loanTitle?.isNotEmpty ?? false)
                          ? loan.loanTitle!
                          : (isGiven ? "قرض مُعطى" : "قرض مأخوذ"),
                      style: TextStyles.font14BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    Text(
                      "${DateFormat('dd MMM yyyy', 'ar').format(loan.date)} • "
                      "${MoneyFormat.decimal(loan.amount / 100)}",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (settled)
                Text(
                  "مسدد",
                  style: TextStyles.font12BlackBold.copyWith(
                    color: appColors.textSecondary,
                  ),
                )
              else
                TextButton(
                  onPressed: onPay,
                  child: Column(
                    children: [
                      Text(
                        MoneyFormat.decimal(remaining / 100),
                        style: TextStyles.font14BlackBold.copyWith(
                          color: color,
                        ),
                      ),
                      Text(
                        isGiven ? "تحصيل" : "سداد",
                        style: TextStyles.font12BlackLight.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinkLoansDialog extends StatefulWidget {
  final List<TransactionModel> loans;
  final List<TransactionModel> all;

  const _LinkLoansDialog({required this.loans, required this.all});

  @override
  State<_LinkLoansDialog> createState() => _LinkLoansDialogState();
}

class _LinkLoansDialogState extends State<_LinkLoansDialog> {
  final _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("ربط قروض موجودة"),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final l in widget.loans)
              CheckboxListTile(
                value: _selected.contains(l.id),
                onChanged: (v) => setState(
                  () =>
                      v == true ? _selected.add(l.id) : _selected.remove(l.id),
                ),
                title: Text(
                  (l.loanTitle?.isNotEmpty ?? false)
                      ? l.loanTitle!
                      : (l.type == TransactionType.giveLoan
                            ? "قرض مُعطى"
                            : "قرض مأخوذ"),
                ),
                subtitle: Text(
                  "${l.type == TransactionType.giveLoan ? "مُعطى" : "مأخوذ"} • "
                  "متبقي ${MoneyFormat.decimal(calculateRemaining(l, widget.all) / 100)}",
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("إلغاء"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _selected.toList()),
          child: const Text("ربط"),
        ),
      ],
    );
  }
}
