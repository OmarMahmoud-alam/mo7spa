import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';
import 'package:mo7spa/features/accounting/people/presentation/widgets/person_form_dialog.dart';

/// Tappable field that picks a person for a loan (or none).
class PersonPickerField extends StatelessWidget {
  final String? selectedPersonId;
  final ValueChanged<PersonModel?> onChanged;

  const PersonPickerField({
    super.key,
    required this.selectedPersonId,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final result = await showPersonPicker(context, selectedPersonId);
    if (result != null) onChanged(result.person);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PeopleCubit, List<PersonModel>>(
      builder: (context, people) {
        final person = context.read<PeopleCubit>().byId(selectedPersonId);
        return InkWell(
          onTap: () => _pick(context),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: appColors.border.withOpacity(0.5)),
            ),
            child: Row(
              children: [
                Icon(Icons.person_outline, color: appColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "الشخص",
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        person?.name ?? "اختر الشخص (اختياري)",
                        style: TextStyles.font14BlackBold.copyWith(
                          color: person == null
                              ? appColors.textSecondary
                              : appColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_left_rounded,
                  color: appColors.textSecondary,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Wraps the choice so "no person" (null) differs from dismissing the sheet.
class _PickResult {
  final PersonModel? person;
  const _PickResult(this.person);
}

/// Opens the person picker. Returns null when dismissed; otherwise a record
/// whose `person` is the choice (null = "no person").
Future<({PersonModel? person})?> showPersonPicker(
  BuildContext context,
  String? selectedPersonId,
) async {
  final result = await showModalBottomSheet<_PickResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: BlocProvider.value(
        value: context.read<PeopleCubit>(),
        child: _PersonSearchSheet(selectedPersonId: selectedPersonId),
      ),
    ),
  );
  return result == null ? null : (person: result.person);
}

class _PersonSearchSheet extends StatefulWidget {
  final String? selectedPersonId;
  const _PersonSearchSheet({required this.selectedPersonId});

  @override
  State<_PersonSearchSheet> createState() => _PersonSearchSheetState();
}

class _PersonSearchSheetState extends State<_PersonSearchSheet> {
  String _query = '';

  Future<void> _addNew() async {
    final created = await showPersonFormDialog(
      context,
      initialName: _query.trim(),
    );
    if (created != null && mounted) {
      Navigator.pop(context, _PickResult(created));
    }
  }

  @override
  Widget build(BuildContext context) {
    final people = context.watch<PeopleCubit>().state;
    final q = _query.trim().toLowerCase();
    final filtered = people
        .where(
          (p) =>
              p.name.toLowerCase().contains(q) ||
              (p.phone?.contains(q) ?? false),
        )
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: appColors.grey,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                decoration: InputDecoration(
                  labelText: "البحث عن شخص",
                  prefixIcon: Icon(Icons.search, color: appColors.primary),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: appColors.surface,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _tile(
                icon: Icons.person_add_alt_1_outlined,
                label: q.isEmpty
                    ? "إضافة شخص جديد"
                    : "إضافة '${_query.trim()}' كشخص جديد",
                color: appColors.primary,
                onTap: _addNew,
              ),
              if (widget.selectedPersonId != null)
                _tile(
                  icon: Icons.person_off_outlined,
                  label: "بدون شخص",
                  color: appColors.textSecondary,
                  onTap: () => Navigator.pop(context, const _PickResult(null)),
                ),
              for (final p in filtered)
                _tile(
                  icon: p.id == widget.selectedPersonId
                      ? Icons.check_circle
                      : Icons.person_outline,
                  label: p.name,
                  subtitle: p.phone,
                  color: appColors.textPrimary,
                  onTap: () => Navigator.pop(context, _PickResult(p)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tile({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    String? subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: appColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: appColors.border.withOpacity(0.5)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyles.font14BlackBold.copyWith(color: color),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
