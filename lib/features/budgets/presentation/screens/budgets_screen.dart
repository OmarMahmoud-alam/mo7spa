import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/app_theme_data.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/core/widgets/ui/app_ui.dart';
import 'package:mo7spa/features/accounting/categories/data/models/category_model.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/budgets/data/budget_math.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/budgets/presentation/widgets/budget_amount_sheet.dart';
import 'package:mo7spa/features/budgets/presentation/widgets/budget_ui.dart';

/// "الميزانيات": this month's budgets with spent / remaining per category.
class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = locator<BudgetRepository>();
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(title: const Text('الميزانيات')),
      body: ValueListenableBuilder<int>(
        valueListenable: repo.revision,
        builder: (context, _, _) => _BudgetsBody(repo: repo),
      ),
    );
  }
}

class _BudgetsBody extends StatelessWidget {
  final BudgetRepository repo;
  const _BudgetsBody({required this.repo});

  Future<void> _addBudget(
    BuildContext context,
    List<CategoryModel> available,
  ) async {
    final picked = await showModalBottomSheet<CategoryModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: appColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 0, 12, 8),
                child: SheetHeader('اختار التصنيف'),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in available)
                      ListTile(
                        leading: Icon(c.iconPoint, color: Color(c.color)),
                        title: Text(c.name),
                        onTap: () => Navigator.pop(ctx, c),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && context.mounted) {
      await showBudgetAmountSheet(
        context,
        categoryId: picked.id,
        categoryName: picked.name,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final categories = locator<CategoryRepository>().getAll();
    final budgets = repo.getAll();
    final statuses = const BudgetCalculator().statuses(
      budgets,
      categories,
      locator<TransactionRepository>().getAll(),
      now,
    );
    final summary = const BudgetCalculator().summary(statuses);
    final byId = {for (final c in categories) c.id: c};
    final available = [
      for (final c in categories)
        if (c.isActive && !budgets.containsKey(c.id)) c,
    ];

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (statuses.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32, bottom: 16),
            child: EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'لسه مفيش ميزانيات',
              message:
                  'حط حد شهري لأي تصنيف، وهنفكرك لما تقرب منه. مش هنمنعك من أي حاجة.',
            ),
          )
        else ...[
          _SummaryCard(summary: summary, now: now),
          const SizedBox(height: 16),
          AppCard(
            child: Column(
              children: [
                for (var i = 0; i < statuses.length; i++) ...[
                  if (i > 0) const Divider(height: 16),
                  BudgetRow(
                    status: statuses[i],
                    now: now,
                    icon: byId[statuses[i].categoryId]?.iconPoint,
                    color: byId[statuses[i].categoryId] == null
                        ? null
                        : Color(byId[statuses[i].categoryId]!.color),
                    onTap: () => showBudgetAmountSheet(
                      context,
                      categoryId: statuses[i].categoryId,
                      categoryName: statuses[i].name,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        if (available.isNotEmpty)
          OutlinedButton.icon(
            onPressed: () => _addBudget(context, available),
            icon: const Icon(Icons.add_rounded),
            label: const Text('ميزانية جديدة'),
          ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            value: repo.alertsEnabled,
            onChanged: repo.setAlertsEnabled,
            title: Text(
              'إشعارات الميزانية',
              style: TextStyles.font14BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            subtitle: const Text('إشعار مرة واحدة لما توصل 80% ومرة لما تعدّي'),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final BudgetSummary summary;
  final DateTime now;
  const _SummaryCard({required this.summary, required this.now});

  @override
  Widget build(BuildContext context) {
    final over = summary.totalSpent > summary.totalBudget;
    final perDay = BudgetCalculator.perDay(summary.remaining, now);
    final white = Colors.white;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: brandGradient,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ميزانية الشهر',
            style: TextStyles.font14BlackMedium.copyWith(
              color: white.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${BudgetText.money(summary.totalSpent)} من ${BudgetText.money(summary.totalBudget)}',
            style: TextStyles.font22BlackBlack.copyWith(color: white),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: summary.fraction,
              minHeight: 8,
              color: over ? const Color(0xFFFFB4AB) : white,
              backgroundColor: white.withValues(alpha: 0.22),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            over
                ? 'زودت ${BudgetText.money(summary.overBy)} عن إجمالي الميزانيات'
                : 'فاضلك ${BudgetText.money(summary.remaining)}',
            style: TextStyles.font14BlackBold.copyWith(color: white),
          ),
          const SizedBox(height: 2),
          Text(
            [
              BudgetText.daysLeftText(now),
              if (perDay != null)
                'عشان تكمّل الشهر، حوالي ${BudgetText.money(perDay)} في اليوم',
            ].join(' • '),
            style: TextStyles.font12BlackLight.copyWith(
              color: white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
