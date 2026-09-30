import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Index of the "custom range" chip in [AnalysisDateFilterChips].
const int customDateFilterIndex = 4;

/// Horizontal chips: today, week, month, year, custom.
class AnalysisDateFilterChips extends StatelessWidget {
  static const _filters = ['اليوم', 'الأسبوع', 'الشهر', 'السنة', 'مخصص'];

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const AnalysisDateFilterChips({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final isSelected = selectedIndex == index;
          return GestureDetector(
            onTap: () => onSelected(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(
                        colors: [appColors.primary, appColors.primaryDark],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: isSelected ? null : appColors.cardBackground,
                borderRadius: BorderRadius.circular(20),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: appColors.primary.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: appColors.shadow.withOpacity(0.05),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  if (index == customDateFilterIndex) ...[
                    Icon(
                      Icons.tune,
                      size: 16,
                      color: isSelected
                          ? Colors.white
                          : appColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    _filters[index],
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: isSelected
                          ? Colors.white
                          : appColors.textSecondary,
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
