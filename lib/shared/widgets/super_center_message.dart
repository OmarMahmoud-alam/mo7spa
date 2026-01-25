import 'package:flutter/material.dart';

import 'super_text.dart';

class SuperCenterMessageWidget extends StatelessWidget {
  const SuperCenterMessageWidget({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(child: SuperText(message));
  }
}
