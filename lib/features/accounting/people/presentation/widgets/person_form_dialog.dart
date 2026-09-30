import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';

/// Adds a person (or edits [person]) and returns the saved one.
Future<PersonModel?> showPersonFormDialog(
  BuildContext context, {
  PersonModel? person,
  String initialName = '',
}) {
  final cubit = context.read<PeopleCubit>();
  final nameController = TextEditingController(
    text: person?.name ?? initialName,
  );
  final phoneController = TextEditingController(text: person?.phone ?? '');

  return showDialog<PersonModel>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        person == null ? "شخص جديد" : "تعديل الشخص",
        style: TextStyles.font16BlackBold.copyWith(
          color: appColors.textPrimary,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameController,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: "الاسم",
              prefixIcon: Icon(Icons.person_outline),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: "رقم الهاتف (اختياري)",
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(
            "إلغاء",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: () async {
            final name = nameController.text.trim();
            if (name.isEmpty) return;
            final phone = phoneController.text.trim();
            final PersonModel saved;
            if (person == null) {
              saved = await cubit.add(name, phone: phone);
            } else {
              saved = PersonModel(
                id: person.id,
                name: name,
                phone: phone.isEmpty ? null : phone,
                notes: person.notes,
                createdAt: person.createdAt,
              );
              await cubit.update(saved);
            }
            if (ctx.mounted) Navigator.pop(ctx, saved);
          },
          child: Text(
            "حفظ",
            style: TextStyles.font14BlackBold.copyWith(
              color: appColors.primary,
            ),
          ),
        ),
      ],
    ),
  );
}
