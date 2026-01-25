import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:mo7spa/core/Router/router.dart';
import 'package:mo7spa/core/extensions/all_extensions.dart';
import 'package:mo7spa/core/general/general_cubit.dart';
import 'package:mo7spa/core/generated/images.dart';
import 'package:mo7spa/core/localization/localization_helper.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/shared/widgets/button_widget.dart';
import 'package:mo7spa/shared/widgets/button_widget_with_card.dart';

class LanguageSelectionScreen extends StatefulWidget {
  const LanguageSelectionScreen({super.key});
  @override
  State<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  String selectedLanguage = 'app_ar';
  @override
  void initState() {
    super.initState();
    selectedLanguage = LocalizationHelper.currentLocalName;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.screenBasicsBG,
      bottomNavigationBar: ButtonWidgetWithCard(
        title: 'تأكيد',
        onTap: () {
          context.pushNamed(Routes.inBoardingScreen);
        },
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),

              // Logo
              /*  Center(
                child: SvgPicture.asset(
                  SvgMangment.country, // Replace with your logo asset
                  // height: 100,
                  //fit: BoxFit.cover,
                ),
              ),
 */
              const SizedBox(height: 24),

              // Title
              Text(
                'اختر لغتك المفضلة',
                textAlign: TextAlign.center,
                style: TextStyles.titleB16,
              ),
              const SizedBox(height: 24),
              Text(
                'حدد اللغة التي ترغب في استخدامها لتخصيص تجربتك داخل التطبيق.',
                style: TextStyles.descriptionB14,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 40),
              ...List.generate(
                LocalizationHelper.localNames.length,
                (index) => LanguageOption(
                  title: LocalizationHelper.localNames[index],
                  isSelected:
                      selectedLanguage == LocalizationHelper.localNames[index],
                  onTap: () {
                    setState(() {
                      selectedLanguage = LocalizationHelper.localNames[index];
                      GeneralCubit.get(
                        context,
                      ).changeLocale(LocalizationHelper.localNames[index]);
                    });
                  },
                ),
              ),
              // Language Options
              const SizedBox(height: 20),

              const Spacer(),

              /*   // Footer
              Column(
                children: [
                  Text(
                    LocalizationHelper.tr.change_language_from_settings,
                    style: TextStyle(
                      color: const Color(0xFF000435),
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'You Can Change The Language Later In The Settings',
                    style: TextStyle(
                      color: LightThemeColors.grey2,
                      fontSize: 12,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
             */
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

class LanguageOption extends StatelessWidget {
  const LanguageOption({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? appColors.borderActive : Colors.transparent,
          ),
          color: appColors.cardBG,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: isSelected ? Color(0xFF121212) : Color(0xFF818181),
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w400 : FontWeight.w300,
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
