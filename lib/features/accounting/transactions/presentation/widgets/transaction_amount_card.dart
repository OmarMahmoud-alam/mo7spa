import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/widgets/bento_tile.dart';

/// The big bento cell: amount typed straight into a large number.
class TransactionAmountCard extends StatefulWidget {
  const TransactionAmountCard({
    super.key,
    required this.controller,
    required this.onChanged,
    this.readOnly = false,
  });

  final TextEditingController controller;
  final VoidCallback? onChanged;
  final bool readOnly;

  @override
  State<TransactionAmountCard> createState() => _TransactionAmountCardState();
}

class _TransactionAmountCardState extends State<TransactionAmountCard> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final big = TextStyles.font22BlackBlack.copyWith(
      fontSize: 44,
      height: 1.05,
      color: Bento.text,
    );
    return BentoTile(
      // The whole cell focuses the field, not just the digits.
      onTap: widget.readOnly ? null : _focus.requestFocus,
      height: 168,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "المبلغ",
            style: TextStyles.font14BlackMedium.copyWith(color: Bento.muted),
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Sized to its text so ج.م sits right after the number.
              Flexible(
                child: IntrinsicWidth(
                  child: TextField(
                    readOnly: widget.readOnly,
                    focusNode: _focus,
                    controller: widget.controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    cursorColor: Bento.accent,
                    style: big,
                    decoration: InputDecoration(
                      hintText: "0",
                      hintStyle: big.copyWith(
                        color: Bento.muted.withValues(alpha: 0.5),
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (_) => widget.onChanged?.call(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 8, bottom: 6),
                child: Text(
                  "ج.م",
                  style: TextStyles.font16BlackBold.copyWith(
                    color: Bento.accent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
