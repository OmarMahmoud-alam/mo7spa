import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/people/presentation/screens/person_details_screen.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_balance_text.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_form_dialog.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

/// Everyone you have loans with, and the net balance with each.
class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          "الأشخاص",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: appColors.primary,
        onPressed: () => showPersonFormDialog(context),
        child: const Icon(Icons.person_add_alt_1, color: Colors.white),
      ),
      body: BlocBuilder<PeopleCubit, List<PersonModel>>(
        builder: (context, people) {
          return BlocBuilder<TransactionsBloc, TransactionsState>(
            builder: (context, txState) {
              final all = txState is TransactionsLoaded
                  ? txState.transactions
                  : <TransactionModel>[];
              if (people.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      "لا يوجد أشخاص بعد.\nأضف شخصًا من الزر بالأسفل أو أثناء إضافة قرض.",
                      textAlign: TextAlign.center,
                      style: TextStyles.font14BlackMedium.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ),
                );
              }

              final summaries = {
                for (final p in people) p.id: personLoanSummary(p.id, all),
              };
              final totalOwedToMe = summaries.values.fold(
                0,
                (s, e) => s + e.owedToMe,
              );
              final totalIOwe = summaries.values.fold(0, (s, e) => s + e.iOwe);
              // People with open balances first, biggest first.
              final sorted = [...people]
                ..sort(
                  (a, b) => summaries[b.id]!.net.abs().compareTo(
                    summaries[a.id]!.net.abs(),
                  ),
                );

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _TotalCard(
                          title: "ليك عند الناس",
                          amount: totalOwedToMe,
                          color: appColors.success,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _TotalCard(
                          title: "عليك للناس",
                          amount: totalIOwe,
                          color: appColors.error,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  for (final p in sorted)
                    _PersonTile(person: p, summary: summaries[p.id]!),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  final String title;
  final int amount;
  final Color color;

  const _TotalCard({
    required this.title,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyles.font12BlackLight.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            MoneyFormat.decimal(amount / 100),
            style: TextStyles.font16BlackBold.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  final PersonModel person;
  final PersonLoanSummary summary;

  const _PersonTile({required this.person, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PersonDetailsScreen(personId: person.id),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: appColors.cardBackground,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: appColors.shadow.withOpacity(0.06),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: PersonBalanceText.color(
                  summary.net,
                ).withOpacity(0.12),
                child: Text(
                  person.name.characters.first,
                  style: TextStyles.font16BlackBold.copyWith(
                    color: PersonBalanceText.color(summary.net),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      style: TextStyles.font14BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "${summary.loans.length} قرض",
                      style: TextStyles.font12BlackLight.copyWith(
                        color: appColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              PersonBalanceText(net: summary.net),
            ],
          ),
        ),
      ),
    );
  }
}
