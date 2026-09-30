import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/amount_detail.dart';
import 'package:mo7spa/features/accounting/loans/presentation/screens/loans_screen.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_picker_field.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/transaction_form_screen.dart';

class LoanCard extends StatelessWidget {
  final TransactionModel loan;
  final List<TransactionModel> allTransactions;
  final bool isGiven;
  final bool isSelectionMode;
  final bool isSelected;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const LoanCard({
    super.key,
    required this.loan,
    required this.allTransactions,
    required this.isGiven,
    this.isSelectionMode = false,
    this.isSelected = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final remainingInCents = calculateRemaining(loan, allTransactions);
    final totalInCents = loan.amount;
    final paidInCents = totalInCents - remainingInCents;
    final progress = paidInCents / totalInCents;

    final remaining = remainingInCents / 100.0;
    final total = totalInCents / 100.0;
    final paid = paidInCents / 100.0;

    final color = isGiven ? appColors.success : appColors.error;
    final personName = context.watch<PeopleCubit>().byId(loan.personId)?.name;

    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withOpacity(0.05)
              : appColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: isSelected
              ? Border.all(color: color, width: 2)
              : Border.all(color: Colors.transparent, width: 2),
          boxShadow: [
            if (!isSelected)
              BoxShadow(
                color: appColors.shadow.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isGiven
                        ? Icons.arrow_upward_rounded
                        : Icons.arrow_downward_rounded,
                    color: color,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (loan.loanTitle?.isNotEmpty ?? false)
                            ? loan.loanTitle!
                            : (personName ?? ""),
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      InkWell(
                        onTap: isSelectionMode
                            ? null
                            : () async {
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
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                personName == null
                                    ? Icons.person_add_alt_1_outlined
                                    : Icons.person_outline,
                                size: 14,
                                color: personName == null
                                    ? appColors.primary
                                    : appColors.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                personName ?? "ربط بشخص",
                                style: TextStyles.font12BlackLight.copyWith(
                                  color: personName == null
                                      ? appColors.primary
                                      : appColors.textSecondary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.edit_outlined,
                                size: 12,
                                color: appColors.textSecondary,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('dd MMM yyyy', 'ar').format(loan.date),
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isGiven ? "مُعطى" : "مأخوذ",
                    style: TextStyles.font12BlackBold.copyWith(color: color),
                  ),
                ),
                if (isSelectionMode) ...[
                  const SizedBox(width: 8),
                  Checkbox(
                    value: isSelected,
                    onChanged: (_) => onTap?.call(),
                    activeColor: color,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),

            // Progress Bar
            Container(
              height: 8,
              width: double.infinity,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0, 1),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.7)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Amount Details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AmountDetail(
                  label: "الإجمالي",
                  amount: MoneyFormat.decimal(total),
                  color: appColors.textSecondary,
                ),
                AmountDetail(
                  label: "المسدد",
                  amount: MoneyFormat.decimal(paid),
                  color: appColors.success,
                ),
                AmountDetail(
                  label: "المتبقي",
                  amount: MoneyFormat.decimal(remaining),
                  color: color,
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Note Section
            if (loan.note != null && loan.note!.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: appColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
              ),
              const SizedBox(height: 16),
            ],

            // Action Button
            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, color.withOpacity(0.8)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MultiBlocProvider(
                          providers: [
                            BlocProvider.value(
                              value: context.read<TransactionsBloc>(),
                            ),
                            BlocProvider.value(
                              value: context.read<AccountsBloc>(),
                            ),
                          ],
                          child: TransactionFormScreen(
                            initialType: isGiven
                                ? TransactionType.collectLoan
                                : TransactionType.repayLoan,
                            initialLoanId: loan.id,
                          ),
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        isGiven ? Icons.call_received : Icons.call_made,
                        color: Colors.white,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isGiven ? "تحصيل" : "سداد",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
