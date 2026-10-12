import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';

/// Icons offered for categories, grouped loosely by what people spend on.
const categoryIcons = <IconData>[
  LucideIcons.utensils,
  LucideIcons.coffee,
  LucideIcons.pizza,
  LucideIcons.shoppingCart,
  LucideIcons.shoppingBag,
  LucideIcons.shirt,
  LucideIcons.bus,
  LucideIcons.car,
  LucideIcons.fuel,
  LucideIcons.trainFront,
  LucideIcons.plane,
  LucideIcons.house,
  LucideIcons.zap,
  LucideIcons.droplet,
  LucideIcons.flame,
  LucideIcons.wifi,
  LucideIcons.smartphone,
  LucideIcons.receipt,
  LucideIcons.heartPulse,
  LucideIcons.pill,
  LucideIcons.stethoscope,
  LucideIcons.graduationCap,
  LucideIcons.bookOpen,
  LucideIcons.baby,
  LucideIcons.dog,
  LucideIcons.gift,
  LucideIcons.partyPopper,
  LucideIcons.film,
  LucideIcons.gamepad2,
  LucideIcons.music,
  LucideIcons.tv,
  LucideIcons.laptop,
  LucideIcons.dumbbell,
  LucideIcons.scissors,
  LucideIcons.sparkles,
  LucideIcons.wrench,
  LucideIcons.truck,
  LucideIcons.package,
  LucideIcons.building2,
  LucideIcons.briefcase,
  LucideIcons.banknote,
  LucideIcons.wallet,
  LucideIcons.creditCard,
  LucideIcons.coins,
  LucideIcons.handCoins,
  LucideIcons.piggyBank,
  LucideIcons.landmark,
  LucideIcons.trendingUp,
  LucideIcons.users,
  LucideIcons.heart,
  LucideIcons.moon,
  LucideIcons.tag,
];

const categoryColors = <int>[
  0xFF0E7C66,
  0xFF2F80ED,
  0xFF5B5BD6,
  0xFF9B51E0,
  0xFFD6409F,
  0xFFE5484D,
  0xFFF76B15,
  0xFFE2A400,
  0xFF30A46C,
  0xFF12A594,
  0xFF6E6A62,
];

/// Live preview plus colour row and icon grid for the category sheet.
class CategoryAppearancePicker extends StatelessWidget {
  final IconData icon;
  final int color;
  final ValueChanged<IconData> onIcon;
  final ValueChanged<int> onColor;

  const CategoryAppearancePicker({
    super.key,
    required this.icon,
    required this.color,
    required this.onIcon,
    required this.onColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    // Older categories may use an icon or colour outside the lists; show it
    // first so the current choice is always visible.
    final icons = categoryIcons.contains(icon)
        ? categoryIcons
        : [icon, ...categoryIcons];
    final colors = categoryColors.contains(color)
        ? categoryColors
        : [color, ...categoryColors];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "اللون",
          style: TextStyles.font14BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: colors.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final value = colors[i];
              final selected = value == color;
              return Semantics(
                button: true,
                selected: selected,
                child: GestureDetector(
                  onTap: () => onColor(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(value),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: selected
                            ? appColors.textPrimary
                            : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                    child: selected
                        ? const Icon(
                            LucideIcons.check,
                            size: 18,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 20),
        Text(
          "الأيقونة",
          style: TextStyles.font14BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 208,
          child: GridView.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 52,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: icons.length,
            itemBuilder: (_, i) {
              final item = icons[i];
              final selected = item == icon;
              return Material(
                color: selected
                    ? c.withValues(alpha: 0.16)
                    : appColors.scaffoldBackground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: selected ? c : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onIcon(item),
                  child: Icon(
                    item,
                    size: 22,
                    color: selected ? c : appColors.textSecondary,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
