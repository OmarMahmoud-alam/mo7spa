import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/budgets/presentation/screens/budgets_screen.dart';
import 'package:mo7spa/features/budgets/presentation/widgets/budget_ui.dart';

/// Compact card on the home screen; only shown when at least one budget has
/// reached 80% this month.
class DashboardBudgets extends StatelessWidget {
  const DashboardBudgets({super.key});

  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<BudgetRepository>()) {
      return const SizedBox.shrink();
    }
    final repo = locator<BudgetRepository>();
    return ValueListenableBuilder<int>(
      valueListenable: repo.revision,
      builder: (context, _, _) =>
          BlocBuilder<TransactionsBloc, TransactionsState>(
            builder: (context, _) {
              final now = DateTime.now();
              final hot = const BudgetCalculator()
                  .statuses(
                    repo.getAll(),
                    locator<CategoryRepository>().getAll(),
                    locator<TransactionRepository>().getAll(),
                    now,
                  )
                  .where((s) => s.level != BudgetLevel.ok)
                  .toList();
              if (hot.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      'الميزانيات',
                      actionLabel: 'عرض الكل',
                      onAction: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BudgetsScreen(),
                        ),
                      ),
                    ),
                    AppCard(
                      child: Column(
                        children: [
                          for (var i = 0; i < hot.length; i++) ...[
                            if (i > 0) const Divider(height: 12),
                            BudgetRow(
                              status: hot[i],
                              now: now,
                              showPace: false,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }
}
