import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

class TransactionDateFilterChips extends StatelessWidget {
  const TransactionDateFilterChips({
    super.key,
    required this.selectedFilter,
    required this.onFilterSelected,
    required this.onCustomDatePressed,
  });

  final int selectedFilter;
  final Function(int) onFilterSelected;
  final VoidCallback onCustomDatePressed;

  @override
  Widget build(BuildContext context) {
    final filters = ['اليوم', 'الأسبوع', 'الشهر', 'السنة', 'مخصص'];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final isSelected = selectedFilter == index;
          return GestureDetector(
            onTap: () {
              if (index == 4) {
                onCustomDatePressed();
              } else {
                onFilterSelected(index);
              }
            },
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
                  if (index == 4) ...[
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
                    filters[index],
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
