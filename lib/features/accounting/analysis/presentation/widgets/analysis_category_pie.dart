import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_card.dart';

/// Expense breakdown by category as a pie chart with a legend.
class AnalysisCategoryPie extends StatelessWidget {
  final List<CategoryData> categories;

  const AnalysisCategoryPie({super.key, required this.categories});

  @override
  Widget build(BuildContext context) {
    final shown = categories.take(6).toList();
    return AnalysisCard(
      title: 'توزيع المصروفات حسب الفئة',
      children: [
        const SizedBox(height: 20),
        SizedBox(
          height: 200,
          child: Row(
            children: [
              Expanded(
                child: PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                    sections: shown.map((cat) {
                      return PieChartSectionData(
                        color: Color(cat.color),
                        value: cat.percentage,
                        title: '${cat.percentage.toStringAsFixed(0)}%',
                        radius: 50,
                        titleStyle: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: shown
                      .map((cat) => _PieLegendRow(cat: cat))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PieLegendRow extends StatelessWidget {
  final CategoryData cat;

  const _PieLegendRow({required this.cat});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: Color(cat.color),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              cat.name,
              style: TextStyles.font12BlackLight.copyWith(
                color: appColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
