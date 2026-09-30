import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/pools/data/models/pool_model.dart';
import 'package:mo7spa/features/accounting/pools/presentation/blocs/pools_bloc.dart';

Future<void> showPoolDeleteDialog(BuildContext context, PoolModel pool) {
  return showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        "حذف الصندوق",
        style: TextStyles.font16BlackBold.copyWith(
          color: appColors.textPrimary,
        ),
      ),
      content: Text(
        "هل أنت متأكد من حذف '${pool.name}'؟",
        style: TextStyles.font14BlackMedium.copyWith(
          color: appColors.textSecondary,
        ),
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
        Container(
          decoration: BoxDecoration(
            color: appColors.error,
            borderRadius: BorderRadius.circular(8),
          ),
          child: TextButton(
            onPressed: () {
              context.read<PoolsBloc>().add(DeletePool(pool.id));
              Navigator.pop(ctx);
            },
            child: Text(
              "حذف",
              style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
            ),
          ),
        ),
      ],
    ),
  );
}
