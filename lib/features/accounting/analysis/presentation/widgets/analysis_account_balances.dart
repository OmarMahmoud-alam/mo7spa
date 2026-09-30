import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_card.dart';

/// Bar chart of the current balance of each account.
class AnalysisAccountBalances extends StatelessWidget {
  final List<AccountBalanceData> balances;

  const AnalysisAccountBalances({super.key, required this.balances});

  @override
  Widget build(BuildContext context) {
    return AnalysisCard(
      title: 'أرصدة الحسابات',
      children: [
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY:
                  balances.fold<double>(0, (max, a) {
                    final bal = a.balance / 100;
                    return bal > max ? bal : max;
                  }) *
                  1.2,
              barGroups: balances.asMap().entries.map((e) {
                final account = e.value;
                return BarChartGroupData(
                  x: e.key,
                  barRods: [
                    BarChartRodData(
                      toY: account.balance / 100,
                      color: Color(account.color),
                      width: 24,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(6),
                        topRight: Radius.circular(6),
                      ),
                    ),
                  ],
                );
              }).toList(),
              titlesData: FlTitlesData(
                show: true,
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 40,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        NumberFormat.compact().format(value),
                        style: TextStyle(
                          color: appColors.textSecondary,
                          fontSize: 10,
                        ),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < balances.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            balances[index].name,
                            style: TextStyle(
                              color: appColors.textSecondary,
                              fontSize: 10,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                getDrawingHorizontalLine: (value) => FlLine(
                  color: appColors.border.withOpacity(0.3),
                  strokeWidth: 1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
