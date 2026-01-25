import 'package:flutter/material.dart';

import 'super_text.dart';

class SuperRadioWidget2 extends StatelessWidget {
  const SuperRadioWidget2({
    required this.value,
    required this.groupValue,
    this.onChanged,
    this.activeColor,
    this.label,
    this.padding,
    this.contentPadding = 10,
    super.key,
  });

  final int value;
  final int groupValue;
  final Function(int)? onChanged;
  final Color? activeColor;
  final String? label;
  final EdgeInsets? padding;
  final double contentPadding;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        //  if(onChanged != null ) onChanged!(value);
      },
      child: Padding(
        padding: padding ?? EdgeInsets.all(contentPadding),
        child: Row(
          children: [
            SizedBox(
              width: 10,
              height: 10,
              child: Radio<int>(
                value: value,
                groupValue: groupValue,
                activeColor: activeColor ?? Theme.of(context).primaryColor,
                onChanged: (v) {
                  if (v == null) return;
                  if (onChanged != null) onChanged!(v);
                },
              ),
            ),
            if (label != null) const SizedBox(width: 10),
            if (label != null) SuperText(label ?? ''),
          ],
        ),
      ),
    );
  }
}
