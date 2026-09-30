import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';

/// Confirms merging / netting the selected loans. Returns the title for the
/// merged loan (may be empty when nothing is merged), or null if cancelled.
Future<String?> showNetLoansSheet(
  BuildContext context, {
  required NettingPreview preview,
  required String initialTitle,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _NetBody(preview: preview, initialTitle: initialTitle),
  );
}

class _NetBody extends StatefulWidget {
  final NettingPreview preview;
  final String initialTitle;

  const _NetBody({required this.preview, required this.initialTitle});

  @override
  State<_NetBody> createState() => _NetBodyState();
}

class _NetBodyState extends State<_NetBody> {
  late final _title = TextEditingController(text: widget.initialTitle);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String _money(int cents) => MoneyFormat.decimal(cents / 100);

  @override
  Widget build(BuildContext context) {
    final p = widget.preview;
    final net = p.resultNet;
    final resultColor = net > 0
        ? appColors.success
        : net < 0
        ? appColors.error
        : appColors.primary;
    final resultText = net > 0
        ? "عليه لك ${_money(net)}"
        : net < 0
        ? "ليه عندك ${_money(-net)}"
        : "الحساب خالص";
    final isNetting = p.offset > 0;

    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: appColors.grey,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isNetting ? "دمج ومقاصة القروض" : "دمج القروض",
                style: TextStyles.font18BlackBold.copyWith(
                  color: appColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isNetting
                    ? "الفلوس اللي ليك واللي عليك بتتقاص مع بعض، ومفيش فلوس بتتحرك من حساباتك."
                    : "القروض المحددة هتتجمع في قرض واحد.",
                style: TextStyles.font12BlackLight.copyWith(
                  color: appColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: appColors.scaffoldBackground,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    if (isNetting) ...[
                      _line("عليه لك", _money(p.owedToMe), appColors.success),
                      _line("ليه عندك", _money(p.iOwe), appColors.error),
                      _line(
                        "هيتقاص",
                        _money(p.offset),
                        appColors.textSecondary,
                      ),
                      const Divider(height: 20),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "النتيجة",
                          style: TextStyles.font14BlackMedium.copyWith(
                            color: appColors.textSecondary,
                          ),
                        ),
                        Text(
                          resultText,
                          style: TextStyles.font16BlackBold.copyWith(
                            color: resultColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (p.willMerge) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _title,
                  decoration: InputDecoration(
                    labelText: "اسم القرض المدموج",
                    prefixIcon: Icon(
                      Icons.merge_type_rounded,
                      color: appColors.primary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: appColors.surface,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: appColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        "إلغاء",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [appColors.primary, appColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.pop(context, _title.text.trim()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          "تأكيد",
                          style: TextStyles.font14BlackBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _line(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          Text(value, style: TextStyles.font14BlackBold.copyWith(color: color)),
        ],
      ),
    );
  }
}
