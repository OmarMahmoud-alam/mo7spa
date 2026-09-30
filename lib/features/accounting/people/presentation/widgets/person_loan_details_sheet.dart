import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_picker_field.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';

/// Full picture of one loan: totals, repayment history, repay / change person.
Future<void> showPersonLoanDetails(BuildContext context, String loanId) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => MultiBlocProvider(
      providers: [
        BlocProvider.value(value: context.read<TransactionsBloc>()),
        BlocProvider.value(value: context.read<AccountsBloc>()),
      ],
      child: _LoanDetailsBody(loanId: loanId, parentContext: context),
    ),
  );
}

class _LoanDetailsBody extends StatelessWidget {
  final String loanId;
  final BuildContext parentContext;

  const _LoanDetailsBody({required this.loanId, required this.parentContext});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TransactionsBloc, TransactionsState>(
      builder: (context, state) {
        final all = state is TransactionsLoaded
            ? state.transactions
            : <TransactionModel>[];
        final loan = all.where((t) => t.id == loanId).firstOrNull;
        if (loan == null) return const SizedBox.shrink();

        final isGiven = loan.type == TransactionType.giveLoan;
        final color = isGiven ? appColors.success : appColors.error;
        final remaining = calculateRemaining(loan, all);
        final paid = loan.amount - remaining;
        final settled = remaining <= 0;
        final progress = loan.amount == 0
            ? 1.0
            : (paid / loan.amount).clamp(0.0, 1.0);
        final repayments =
            all.where((t) => t.relatedTransactionId == loan.id).toList()
              ..sort((a, b) => b.date.compareTo(a.date));
        final accounts = context.read<AccountsBloc>().state is AccountsLoaded
            ? (context.read<AccountsBloc>().state as AccountsLoaded).accounts
            : [];
        String? accountName(String? id) =>
            accounts.where((a) => a.id == id).firstOrNull?.name;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          decoration: BoxDecoration(
            color: appColors.cardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          (loan.loanTitle?.isNotEmpty ?? false)
                              ? loan.loanTitle!
                              : (isGiven ? "قرض مُعطى" : "قرض مأخوذ"),
                          style: TextStyles.font18BlackBold.copyWith(
                            color: appColors.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          isGiven ? "مُعطى" : "مأخوذ",
                          style: TextStyles.font12BlackBold.copyWith(
                            color: color,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('dd MMMM yyyy', 'ar').format(loan.date),
                    style: TextStyles.font12BlackLight.copyWith(
                      color: appColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.07),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _stat(
                              "الإجمالي",
                              loan.amount,
                              appColors.textPrimary,
                            ),
                            _stat("المسدد", paid, appColors.success),
                            _stat(
                              "المتبقي",
                              remaining < 0 ? 0 : remaining,
                              settled ? appColors.success : color,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: color.withOpacity(0.15),
                            valueColor: AlwaysStoppedAnimation(
                              settled ? appColors.success : color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (loan.note != null && loan.note!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Icon(
                          Icons.note_alt_outlined,
                          size: 16,
                          color: appColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            loan.note!,
                            style: TextStyles.font12BlackBold.copyWith(
                              color: appColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    isGiven ? "التحصيلات" : "السدادات",
                    style: TextStyles.font14BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (repayments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        isGiven
                            ? "لم يتم تحصيل شيء بعد"
                            : "لم يتم سداد شيء بعد",
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ),
                  for (final r in repayments)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: appColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 18,
                            color: appColors.success,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  DateFormat(
                                    'dd MMM yyyy',
                                    'ar',
                                  ).format(r.date),
                                  style: TextStyles.font12BlackBold.copyWith(
                                    color: appColors.textPrimary,
                                  ),
                                ),
                                if (r.type == TransactionType.loanOffset)
                                  Text(
                                    "مقاصة مع قرض آخر",
                                    style: TextStyles.font12BlackLight.copyWith(
                                      color: appColors.textSecondary,
                                    ),
                                  )
                                else if (accountName(
                                      r.fromAccountId ?? r.toAccountId,
                                    ) !=
                                    null)
                                  Text(
                                    accountName(
                                      r.fromAccountId ?? r.toAccountId,
                                    )!,
                                    style: TextStyles.font12BlackLight.copyWith(
                                      color: appColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            MoneyFormat.decimal(r.amount / 100),
                            style: TextStyles.font14BlackBold.copyWith(
                              color: appColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: appColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            Icons.person_outline,
                            size: 18,
                            color: appColors.textSecondary,
                          ),
                          label: Text(
                            "تغيير الشخص",
                            style: TextStyles.font14BlackBold.copyWith(
                              color: appColors.textSecondary,
                            ),
                          ),
                          onPressed: () async {
                            final r = await showPersonPicker(
                              context,
                              loan.personId,
                            );
                            if (r == null || !context.mounted) return;
                            context.read<TransactionsBloc>().add(
                              AssignLoansToPerson(
                                loanIds: [loan.id],
                                personId: r.person?.id,
                              ),
                            );
                          },
                        ),
                      ),
                      if (!settled) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [color, color.withOpacity(0.8)],
                              ),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: color.withOpacity(0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(
                                Icons.payments_outlined,
                                color: Colors.white,
                                size: 18,
                              ),
                              label: Text(
                                isGiven ? "تحصيل" : "سداد",
                                style: TextStyles.font14BlackBold.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                                Navigator.push(
                                  parentContext,
                                  MaterialPageRoute(
                                    builder: (_) => TransactionFormScreen(
                                      initialType: isGiven
                                          ? TransactionType.collectLoan
                                          : TransactionType.repayLoan,
                                      initialLoanId: loan.id,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _stat(String label, int cents, Color color) {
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
