import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';

/// Represents the parsed result from voice input.
///
/// The [rawText] always contains the full spoken text, which is used as the note.
class VoiceTransactionResult {
  final TransactionType type;
  final double? amount;
  final String? matchedAccountName;
  final String? matchedAccountId;
  final String rawText;

  const VoiceTransactionResult({
    required this.type,
    required this.rawText,
    this.amount,
    this.matchedAccountName,
    this.matchedAccountId,
  });
}
