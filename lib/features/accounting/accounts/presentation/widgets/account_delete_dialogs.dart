import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/blocs/transactions_bloc.dart';

const _confirmWord = 'delete';

/// Three-step confirmation before deleting an account and ALL its transactions:
/// 1) warning with the affected count, 2) final "are you sure",
/// 3) the user must type "delete".
Future<void> showAccountDeleteFlow(
  BuildContext context,
  AccountModel account,
) async {
  final accountsBloc = context.read<AccountsBloc>();
  final transactionsBloc = context.read<TransactionsBloc>();
  final txState = transactionsBloc.state;
  final count = txState is TransactionsLoaded
      ? txState.transactions.where((t) => t.involvesAccount(account.id)).length
      : 0;

  final step1 = await _confirm(
    context,
    title: "حذف الحساب",
    message:
        "سيتم حذف حساب '${account.name}' وكل المعاملات المرتبطة به ($count معاملة) "
        "نهائيًا، بما فيها سدادات القروض المرتبطة.",
    action: "متابعة",
  );
  if (step1 != true || !context.mounted) return;

  final step2 = await _confirm(
    context,
    title: "تأكيد نهائي",
    message: "لا يمكن التراجع عن هذا الإجراء. هل أنت متأكد تمامًا؟",
    action: "نعم، متأكد",
  );
  if (step2 != true || !context.mounted) return;

  final step3 = await showDialog<bool>(
    context: context,
    builder: (_) => _TypeToConfirmDialog(accountName: account.name),
  );
  if (step3 != true) return;

  accountsBloc.add(DeleteAccount(account.id));
  transactionsBloc.add(LoadTransactions());
}

Future<bool?> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        title,
        style: TextStyles.font16BlackBold.copyWith(
          color: appColors.textPrimary,
        ),
      ),
      content: Text(
        message,
        style: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(
            "إلغاء",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: appColors.error,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              action,
              style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}

class _TypeToConfirmDialog extends StatefulWidget {
  final String accountName;
  const _TypeToConfirmDialog({required this.accountName});

  @override
  State<_TypeToConfirmDialog> createState() => _TypeToConfirmDialogState();
}

class _TypeToConfirmDialogState extends State<_TypeToConfirmDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = _controller.text.trim().toLowerCase() == _confirmWord;
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        "اكتب $_confirmWord للتأكيد",
        style: TextStyles.font16BlackBold.copyWith(
          color: appColors.textPrimary,
        ),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textDirection: TextDirection.ltr,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: _confirmWord,
          helperText: "حذف '${widget.accountName}' نهائيًا",
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            "إلغاء",
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
        ),
        TextButton(
          onPressed: matches ? () => Navigator.pop(context, true) : null,
          child: Text(
            "حذف نهائيًا",
            style: TextStyles.font14BlackBold.copyWith(
              color: matches ? appColors.error : appColors.grey,
            ),
          ),
        ),
      ],
    );
  }
}
