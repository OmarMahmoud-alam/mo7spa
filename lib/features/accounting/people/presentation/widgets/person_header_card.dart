import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/money_format.dart';
import 'package:mo7spa/features/accounting/loans/data/loan_math.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';

/// Gradient summary card: avatar, name, net balance and the two directions.
class PersonHeaderCard extends StatelessWidget {
  final PersonModel person;
  final PersonLoanSummary summary;

  const PersonHeaderCard({
    super.key,
    required this.person,
    required this.summary,
  });

  Future<void> _call(BuildContext context, String phone) async {
    final uri = Uri(scheme: 'tel', path: phone.replaceAll(' ', ''));
    bool ok = false;
    try {
      ok = await launchUrl(uri);
    } catch (_) {}
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("تعذر فتح تطبيق الاتصال")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final net = summary.net;
    final base = net > 0
        ? appColors.success
        : net < 0
        ? appColors.error
        : appColors.primary;
    final headline = net > 0
        ? "عليه لك"
        : net < 0
        ? "ليه عندك"
        : "الحساب خالص";

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [base, Color.lerp(base, Colors.black, 0.35)!],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: base.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: Text(
                  person.name.characters.first,
                  style: TextStyles.font18BlackBold.copyWith(
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.name,
                      style: TextStyles.font16BlackBold.copyWith(
                        color: Colors.white,
                      ),
                    ),
                    if (person.phone != null)
                      Text(
                        person.phone!,
                        style: TextStyles.font12BlackLight.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                  ],
                ),
              ),
              if (person.phone != null)
                IconButton.filled(
                  tooltip: "اتصال",
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.22),
                  ),
                  icon: const Icon(Icons.call, color: Colors.white),
                  onPressed: () => _call(context, person.phone!),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            headline,
            style: TextStyles.font14BlackMedium.copyWith(color: Colors.white70),
          ),
          if (net != 0) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  MoneyFormat.decimal(net.abs() / 100),
                  style: TextStyles.font22BlackBlack.copyWith(
                    color: Colors.white,
                    fontSize: 32,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  "ج.م",
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _chip(
                  Icons.south_west_rounded,
                  "عليه لك",
                  summary.owedToMe,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _chip(
                  Icons.north_east_rounded,
                  "ليه عندك",
                  summary.iOwe,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label, int cents) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.white),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyles.font12BlackLight.copyWith(
                    color: Colors.white70,
                  ),
                ),
                Text(
                  MoneyFormat.decimal(cents / 100),
                  style: TextStyles.font14BlackBold.copyWith(
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
