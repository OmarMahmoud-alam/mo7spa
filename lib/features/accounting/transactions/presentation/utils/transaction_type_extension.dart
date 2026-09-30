import 'package:flutter/material.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

extension TransactionTypeUI on TransactionType {
  String get label {
    switch (this) {
      case TransactionType.pay:
        return "صرف";
      case TransactionType.gain:
        return "إيراد";
      case TransactionType.accountTransfer:
        return "تحويل";
      case TransactionType.getLoan:
        return "استلام قرض";
      case TransactionType.giveLoan:
        return "إعطاء قرض";
      case TransactionType.repayLoan:
        return "سداد قرض";
      case TransactionType.collectLoan:
        return "تحصيل قرض";
      case TransactionType.accountToPoolTransfer:
        return "إيداع في صندوق";
      case TransactionType.poolToAccountTransfer:
        return "سحب من صندوق";
      case TransactionType.gameyaPayment:
        return "دفعة جمعية";
      case TransactionType.gameyaIncome:
        return "استلام جمعية";
      case TransactionType.loanOffset:
        return "مقاصة قروض";
    }
  }

  IconData get icon {
    switch (this) {
      case TransactionType.pay:
        return Icons.arrow_upward_rounded;
      case TransactionType.gain:
        return Icons.arrow_downward_rounded;
      case TransactionType.accountTransfer:
        return Icons.swap_horiz_rounded;
      case TransactionType.getLoan:
        return Icons.account_balance_wallet_rounded;
      case TransactionType.giveLoan:
        return Icons.money_off_rounded;
      case TransactionType.repayLoan:
        return Icons.assignment_return_rounded;
      case TransactionType.collectLoan:
        return Icons.request_quote_rounded;
      case TransactionType.accountToPoolTransfer:
        return Icons.move_to_inbox_rounded;
      case TransactionType.poolToAccountTransfer:
        return Icons.outbox_rounded;
      case TransactionType.gameyaPayment:
        return Icons.group_remove_rounded;
      case TransactionType.gameyaIncome:
        return Icons.group_add_rounded;
      case TransactionType.loanOffset:
        return Icons.compare_arrows_rounded;
    }
  }

  Color get color {
    switch (this) {
      case TransactionType.accountTransfer:
      case TransactionType.accountToPoolTransfer:
      case TransactionType.poolToAccountTransfer:
      case TransactionType.loanOffset:
        return appColors.primary; // Neutral
      case TransactionType.gain:
      case TransactionType.getLoan:
      case TransactionType.collectLoan:
      case TransactionType.gameyaIncome:
        return appColors.success; // Positive
      case TransactionType.pay:
      case TransactionType.giveLoan:
      case TransactionType.repayLoan:
      case TransactionType.gameyaPayment:
      default:
        return appColors.error; // Negative
    }
  }

  String get amountPrefix {
    switch (this) {
      case TransactionType.accountTransfer:
      case TransactionType.accountToPoolTransfer:
      case TransactionType.poolToAccountTransfer:
      case TransactionType.loanOffset:
        return ""; // Neutral
      case TransactionType.gain:
      case TransactionType.getLoan:
      case TransactionType.collectLoan:
      case TransactionType.gameyaIncome:
        return "+"; // Positive
      case TransactionType.pay:
      case TransactionType.giveLoan:
      case TransactionType.repayLoan:
      case TransactionType.gameyaPayment:
      default:
        return "-"; // Negative
    }
  }
}

/// Which account fields the transaction form shows for a type.
extension TransactionFormRules on TransactionType {
  bool get showsFromAccount =>
      this != TransactionType.gain &&
      this != TransactionType.getLoan &&
      this != TransactionType.poolToAccountTransfer &&
      this != TransactionType.collectLoan;

  bool get showsToAccount =>
      this == TransactionType.gain ||
      this == TransactionType.getLoan ||
      this == TransactionType.accountTransfer ||
      this == TransactionType.poolToAccountTransfer ||
      this == TransactionType.collectLoan;

  bool get allowsSplit =>
      this == TransactionType.pay ||
      this == TransactionType.gain ||
      this == TransactionType.accountTransfer;
}
