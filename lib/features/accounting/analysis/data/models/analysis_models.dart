class CategoryData {
  final String categoryId;
  final String name;
  final int totalAmount;
  final int color;
  final double percentage;

  const CategoryData({
    required this.categoryId,
    required this.name,
    required this.totalAmount,
    required this.color,
    required this.percentage,
  });
}

class DailyData {
  final DateTime date;
  final int income;
  final int expense;

  const DailyData({
    required this.date,
    required this.income,
    required this.expense,
  });
}

class AccountBalanceData {
  final String accountId;
  final String name;
  final int balance;
  final int color;

  const AccountBalanceData({
    required this.accountId,
    required this.name,
    required this.balance,
    required this.color,
  });
}
