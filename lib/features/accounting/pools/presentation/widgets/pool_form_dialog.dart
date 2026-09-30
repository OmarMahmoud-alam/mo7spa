import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';
import 'package:mo7spa/features/accounting/pools/presentation/widgets/pool_form_fields.dart';

/// Shows the create/edit pool sheet. Pass [pool] to edit an existing one.
Future<void> showPoolFormSheet(BuildContext context, {PoolModel? pool}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _PoolFormSheet(hostContext: context, pool: pool),
  );
}

class _PoolFormSheet extends StatefulWidget {
  final BuildContext hostContext;
  final PoolModel? pool;

  const _PoolFormSheet({required this.hostContext, this.pool});

  @override
  State<_PoolFormSheet> createState() => _PoolFormSheetState();
}

class _PoolFormSheetState extends State<_PoolFormSheet> {
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  late DateTime _selectedDate;
  late bool _isFinished;

  PoolModel? get _pool => widget.pool;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _pool?.name);
    _amountController = TextEditingController(
      text: _pool != null ? (_pool!.amount / 100).toString() : "0",
    );
    _notesController = TextEditingController(text: _pool?.notes);
    _selectedDate = _pool?.startDate ?? DateTime.now();
    _isFinished = _pool?.isFinished ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (_nameController.text.isEmpty) return;
    final newPool = PoolModel(
      id: _pool?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text,
      amount: (double.parse(_amountController.text) * 100).toInt(),
      startDate: _selectedDate,
      notes: _notesController.text,
      isFinished: _isFinished,
    );
    final bloc = widget.hostContext.read<PoolsBloc>();
    if (_pool == null) {
      bloc.add(AddPool(newPool));
    } else {
      bloc.add(UpdatePool(newPool));
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PoolSheetBody(
      children: [
        Text(
          _pool == null ? "صندوق جديد" : "تعديل الصندوق",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 24),
        PoolTextField(
          controller: _nameController,
          label: "اسم الصندوق",
          icon: Icons.savings_outlined,
        ),
        const SizedBox(height: 16),
        PoolTextField(
          controller: _amountController,
          label: "المبلغ المستهدف",
          icon: Icons.attach_money,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 16),
        PoolTextField(
          controller: _notesController,
          label: "ملاحظات",
          icon: Icons.note_outlined,
        ),
        const SizedBox(height: 16),
        PoolDateSelector(
          selectedDate: _selectedDate,
          onChanged: (date) => setState(() => _selectedDate = date),
        ),
        const SizedBox(height: 12),
        _finishedToggle(),
        const SizedBox(height: 24),
        PoolDialogButtons(onSave: _save),
      ],
    );
  }

  Widget _finishedToggle() {
    return InkWell(
      onTap: () => setState(() => _isFinished = !_isFinished),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: appColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: appColors.border),
        ),
        child: Row(
          children: [
            Icon(
              _isFinished ? Icons.check_box : Icons.check_box_outline_blank,
              color: appColors.primary,
            ),
            const SizedBox(width: 12),
            Text(
              "تم الانتهاء من الصندوق",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
