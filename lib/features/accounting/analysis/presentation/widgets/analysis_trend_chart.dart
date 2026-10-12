import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/analysis/data/models/analysis_models.dart';
import 'package:mo7spa/features/accounting/analysis/presentation/widgets/analysis_card.dart';

/// Income vs expense line chart card with a legend.
class AnalysisTrendChart extends StatelessWidget {
  final List<DailyData> dailyTrend;

  const AnalysisTrendChart({super.key, required this.dailyTrend});

  @override
  Widget build(BuildContext context) {
    return AnalysisCard(
      title: 'اتجاه الإيرادات والمصروفات',
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            _LegendItem(label: 'الإيرادات', color: appColors.success),
            const SizedBox(width: 16),
            _LegendItem(label: 'المصروفات', color: appColors.error),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 200,
          child: dailyTrend.isEmpty
              ? Center(
                  child: Text(
                    'لا توجد بيانات',
                    style: TextStyle(color: appColors.textSecondary),
                  ),
                )
              : _TrendLineChart(data: dailyTrend),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;

  const _LegendItem({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _TrendLineChart extends StatelessWidget {
  final List<DailyData> data;

  const _TrendLineChart({required this.data});

  @override
  Widget build(BuildContext context) {
    // Points are already summed per day/week/month by the calculator.
    final sampledData = data;
    final monthly =
        data.length > 1 && data[1].date.difference(data[0].date).inDays >= 28;

    final maxY = sampledData.fold<double>(0, (max, d) {
      final highest = (d.income > d.expense ? d.income : d.expense) / 100;
      return highest > max ? highest : max;
    });

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: maxY > 0 ? maxY / 4 : 1,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: appColors.border.withOpacity(0.3), strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: (sampledData.length / 5).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index >= 0 && index < sampledData.length) {
                  return Text(
                    monthly
                        ? DateFormat(
                            'MMM',
                            'ar',
                          ).format(sampledData[index].date)
                        : DateFormat('d/M').format(sampledData[index].date),
                    style: TextStyle(
                      color: appColors.textSecondary,
                      fontSize: 10,
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              interval: maxY > 0 ? maxY / 4 : 1,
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
        ),
        borderData: FlBorderData(show: false),
        minX: 0,
        maxX: (sampledData.length - 1).toDouble(),
        minY: 0,
        maxY: maxY * 1.1,
        lineBarsData: [
          _line(
            sampledData.asMap().entries.map((e) {
              return FlSpot(e.key.toDouble(), e.value.income / 100);
            }).toList(),
            appColors.success,
          ),
          _line(
            sampledData.asMap().entries.map((e) {
              return FlSpot(e.key.toDouble(), e.value.expense / 100);
            }).toList(),
            appColors.error,
          ),
        ],
      ),
    );
  }

  LineChartBarData _line(List<FlSpot> spots, Color color) {
    return LineChartBarData(
      spots: spots,
      isCurved: true,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 3,
      isStrokeCapRound: true,
      dotData: const FlDotData(show: false),
      belowBarData: BarAreaData(show: true, color: color.withOpacity(0.1)),
    );
  }
}
