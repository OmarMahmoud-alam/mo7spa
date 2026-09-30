import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/features/accounting/categories/presentation/widgets/category_sheet_parts.dart';
import 'package:mo7spa/features/accounting/people/data/models/person_model.dart';
import 'package:mo7spa/features/accounting/people/presentation/blocs/people_cubit.dart';

/// Bottom sheet to add a person (or edit [person]); returns the saved one.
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

  return showModalBottomSheet<PersonModel>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => CategorySheetFrame(
      children: [
        CategorySheetTitle(person == null ? "شخص جديد" : "تعديل الشخص"),
        const SizedBox(height: 24),
        CategorySheetTextField(
          controller: nameController,
          label: "الاسم",
          icon: Icons.person_outline,
          autofocus: true,
        ),
        const SizedBox(height: 16),
        CategorySheetTextField(
          controller: phoneController,
          label: "رقم الهاتف (اختياري)",
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 24),
        CategorySheetActions(
          onSave: () async {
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
        ),
      ],
    ),
  );
}
