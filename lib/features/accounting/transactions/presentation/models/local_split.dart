import 'package:flutter/material.dart';

class LocalSplit {
  String? accountId;
  final TextEditingController amountController = TextEditingController();
  final TextEditingController expenseController = TextEditingController();
  bool isPercentage = false;

  void dispose() {
    amountController.dispose();
    expenseController.dispose();
  }
}
