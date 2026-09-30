import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';

class AccountingService {
  final TransactionRepository _transactionRepo;
  final AccountRepository _accountRepo;

  AccountingService({
    required TransactionRepository transactionRepo,
    required AccountRepository accountRepo,
  }) : _transactionRepo = transactionRepo,
       _accountRepo = accountRepo;

  /// Calculates the current balance for an account derived from the ledger.
  int getAccountBalance(String accountId) {
    final account = _accountRepo.get(accountId);
    if (account == null) return 0;
    return balanceFromLedger(
      accountId,
      account.initialBalance,
      _transactionRepo.getAll(),
    );
  }

  /// The one balance formula. Also used by the home-widget background isolate,
  /// which has no repositories, so it must stay free of app state.
  static int balanceFromLedger(
    String accountId,
    int initialBalance,
    Iterable<TransactionModel> transactions,
  ) {
    int balance = initialBalance;

    for (var t in transactions) {
      final expense = t.expenseAmount;

      // New Splits Logic
      bool handledBySplits = false;
      if (t.fromSplits != null && t.fromSplits!.isNotEmpty) {
        for (var s in t.fromSplits!) {
          if (s.accountId == accountId) {
            balance -= (s.amount + s.expenseAmount);
          }
        }
        handledBySplits = true;
      }
      if (t.toSplits != null && t.toSplits!.isNotEmpty) {
        for (var s in t.toSplits!) {
          if (s.accountId == accountId) {
            balance += (s.amount - s.expenseAmount);
          }
        }
        handledBySplits = true;
      }

      if (handledBySplits) continue;

      // Legacy Logic
      // 1. Expense / Pay
      if (t.type == TransactionType.pay && t.fromAccountId == accountId) {
        balance -= (t.amount + expense);
      }
      // 2. Income / Gain
      else if (t.type == TransactionType.gain && t.toAccountId == accountId) {
        balance += (t.amount - expense);
      }
      // 3. Give Loan (Money leaves account)
      else if (t.type == TransactionType.giveLoan &&
          t.fromAccountId == accountId) {
        balance -= (t.amount + expense);
      }
      // 4. Get Loan (Money enters account)
      else if (t.type == TransactionType.getLoan &&
          t.toAccountId == accountId) {
        balance += (t.amount - expense);
      }
      // 5. Account Transfer
      else if (t.type == TransactionType.accountTransfer) {
        if (t.fromAccountId == accountId) {
          balance -= (t.amount + expense);
        } else if (t.toAccountId == accountId) {
          balance += t.amount;
        }
      }
      // 6. Pool to Account
      else if (t.type == TransactionType.poolToAccountTransfer &&
          t.toAccountId == accountId) {
        // The fee is charged to the pool only (see getPoolBalance).
        balance += t.amount;
      }
      // 7. Account to Pool
      else if (t.type == TransactionType.accountToPoolTransfer &&
          t.fromAccountId == accountId) {
        balance -= (t.amount + expense);
      }
      // 8. Repay Loan (Money leaves account)
      else if (t.type == TransactionType.repayLoan &&
          t.fromAccountId == accountId) {
        balance -= (t.amount + expense);
      }
      // 9. Collect Loan (Money enters account when collecting from someone)
      else if (t.type == TransactionType.collectLoan &&
          t.toAccountId == accountId) {
        balance += (t.amount - expense);
      }
      // 10. Gam'eya Payment (expense - money leaves account)
      else if (t.type == TransactionType.gameyaPayment &&
          t.fromAccountId == accountId) {
        balance -= t.amount;
      }
      // 11. Gam'eya Income (money enters account on my turn)
      else if (t.type == TransactionType.gameyaIncome &&
          t.toAccountId == accountId) {
        balance += t.amount;
      }
    }
    return balance;
  }

  /// Calculates current amount in a Pool
  int getPoolBalance(String poolId) {
    // Assuming pools start at 0 and accumulate via transfers.
    // If PoolModel.amount is "Remote/Physical Cash" initial amount, we should add it.
    // Let's assume it starts at 0.
    int balance = 0;
    final transactions = _transactionRepo.getAll();

    for (var t in transactions) {
      if (t.poolId == poolId) {
        if (t.type == TransactionType.accountToPoolTransfer) {
          balance += t.amount;
        } else if (t.type == TransactionType.poolToAccountTransfer) {
          balance -= (t.amount + (t.expenseAmount));
        }
      }
    }
    return balance;
  }

  /// Get total balance across all accounts
  int getTotalBalance() {
    final accounts = _accountRepo.getAll();
    int total = 0;
    for (var account in accounts) {
      total += getAccountBalance(account.id);
    }
    return total;
  }
}
