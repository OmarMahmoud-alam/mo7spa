import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:mo7spa/features/accounting/transactions/data/models/transaction_model.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:mo7spa/core/utils/arabic_text.dart';
import 'voice_transaction_result.dart';

/// Status of the voice input session.
enum VoiceInputStatus { idle, listening, processing, done, error }

/// Service that handles speech-to-text and parses Arabic voice commands
/// into transaction data.
///
/// Supported patterns:
/// - "صرفت 50" or "دفعت 50" → pay 50
/// - "صرف 100 من فودافون كاش" → pay 100 from matched account
/// - "دخل 200 على البنك" → gain 200 to matched account
/// - "استلمت 300" → gain 300
///
/// The entire spoken text is always saved as the transaction note.
class VoiceTransactionService {
  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;

  /// Status listener of the current session; the engine's callbacks are
  /// registered once in [initialize], so they forward here.
  void Function(VoiceInputStatus status)? _onStatusChange;

  /// Engine code of the last error (e.g. `error_network`), for [errorText].
  String? lastError;

  /// What to tell the user for [lastError].
  String get errorText => switch (lastError) {
    'error_language_not_supported' || 'error_language_unavailable' =>
      'العربي مش متاح للتعرف على الصوت هنا. نزّل اللغة العربية من إعدادات '
          'Google ← التعرف على الكلام',
    'error_network' || 'error_network_timeout' || 'error_server' =>
      'التعرف على الصوت محتاج نت، أو نزّل العربي من إعدادات Google '
          'عشان يشتغل من غير نت',
    'error_busy' => 'الميكروفون مشغول، جرّب تاني كمان شوية',
    _ => 'مقدرتش أشغل الميكروفون، اتأكد من الصلاحيات',
  };

  /// Arabic keywords that indicate a "pay" transaction.
  static const List<String> _payKeywords = [
    'صرفت',
    'صرف',
    'دفعت',
    'دفع',
    'سحبت',
    'سحب',
    'اشتريت',
    'شراء',
    'حولت',
  ];

  /// Arabic keywords that indicate a "gain" transaction.
  static const List<String> _gainKeywords = [
    'دخل',
    'استلمت',
    'استلم',
    'قبضت',
    'قبض',
    'ايراد',
    'إيراد',
    'حصلت',
    'جالي',
    'جاني',
  ];

  /// Prepositions used to locate account names in the text.
  static const List<String> _accountPrepositions = [
    'من',
    'على',
    'علي',
    'ع',
    'في',
    'فى',
    'لـ',
    'ل',
  ];

  void _handleError(SpeechRecognitionError error) {
    debugPrint('Speech error: ${error.errorMsg}');
    lastError = error.errorMsg;
    // Silence or nothing understood just ends the session.
    const quiet = {'error_no_match', 'error_speech_timeout'};
    _onStatusChange?.call(
      quiet.contains(error.errorMsg)
          ? VoiceInputStatus.idle
          : VoiceInputStatus.error,
    );
  }

  // Without this the UI stays on "listening" after a timeout or stop.
  void _handleStatus(String status) {
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      _onStatusChange?.call(VoiceInputStatus.idle);
    }
  }

  /// Initializes the speech-to-text engine.
  ///
  /// [SpeechToText] is a singleton that keeps the listeners of its first
  /// initialize call, so they are pointed at this service again here (each
  /// screen has its own service).
  Future<bool> initialize() async {
    _speech.errorListener = _handleError;
    _speech.statusListener = _handleStatus;
    if (_isInitialized) return true;
    _isInitialized = await _speech.initialize(
      onError: _handleError,
      onStatus: _handleStatus,
    );
    return _isInitialized;
  }

  /// Whether the service is currently listening.
  bool get isListening => _speech.isListening;

  /// Starts listening for speech.
  ///
  /// Calls [onResult] with intermediate and final results.
  /// Calls [onStatusChange] when the listening status changes.
  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    void Function(VoiceInputStatus status)? onStatusChange,
  }) async {
    _onStatusChange = onStatusChange;
    lastError = null;
    if (!await initialize()) {
      onStatusChange?.call(VoiceInputStatus.error);
      return;
    }
    // A session left running by another screen makes Android answer
    // "error_busy".
    if (_speech.isListening) await _speech.cancel();

    onStatusChange?.call(VoiceInputStatus.listening);

    await _speech.listen(
      onResult: (SpeechRecognitionResult result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: 'ar_EG',
        listenMode: ListenMode.dictation,
        cancelOnError: true,
        listenFor: const Duration(seconds: 15),
        pauseFor: const Duration(seconds: 3),
      ),
    );
  }

  /// Stops listening.
  Future<void> stopListening() async {
    _onStatusChange?.call(VoiceInputStatus.idle);
    await _speech.stop();
  }

  /// Cancels the current listening session.
  Future<void> cancel() async {
    await _speech.cancel();
  }

  /// Parses Arabic text into a [VoiceTransactionResult].
  ///
  /// [accounts] is the list of all available accounts for name matching.
  VoiceTransactionResult parseText(String text, List<AccountModel> accounts) {
    final normalized = _normalizeArabic(text.trim());
    final words = normalized.split(RegExp(r'\s+'));

    // 1. Detect transaction type
    final type = _detectType(words);

    // 2. Extract amount
    final amount = _extractAmount(words);

    // 3. Match account name
    String? matchedAccountName;
    String? matchedAccountId;
    final accountMatch = _matchAccount(normalized, accounts);
    if (accountMatch != null) {
      matchedAccountName = accountMatch.name;
      matchedAccountId = accountMatch.id;
    }

    return VoiceTransactionResult(
      type: type,
      amount: amount,
      matchedAccountName: matchedAccountName,
      matchedAccountId: matchedAccountId,
      rawText: text,
    );
  }

  /// Detects the transaction type from keywords in the spoken words.
  TransactionType _detectType(List<String> words) {
    for (final word in words) {
      final normalized = _normalizeArabic(word);
      if (_payKeywords.any((kw) => normalized.contains(_normalizeArabic(kw)))) {
        return TransactionType.pay;
      }
      if (_gainKeywords.any(
        (kw) => normalized.contains(_normalizeArabic(kw)),
      )) {
        return TransactionType.gain;
      }
    }
    // Default to pay
    return TransactionType.pay;
  }

  /// Extracts a numeric amount from the spoken words.
  double? _extractAmount(List<String> words) {
    for (final word in words) {
      // Convert Arabic-Indic numerals to Western
      final westernized = _arabicToWesternNumerals(word);
      final value = double.tryParse(westernized);
      if (value != null && value > 0) {
        return value;
      }
    }
    return null;
  }

  /// Matches an account name from the spoken text.
  ///
  /// Looks for text after prepositions (من, على, etc.) and tries to
  /// fuzzy-match against the available account names.
  AccountModel? _matchAccount(String text, List<AccountModel> accounts) {
    if (accounts.isEmpty) return null;

    final normalizedText = _normalizeArabic(text);

    // Strategy 1: Look for text after prepositions
    for (final prep in _accountPrepositions) {
      final prepIndex = normalizedText.indexOf(' $prep ');
      if (prepIndex != -1) {
        final afterPrep = normalizedText
            .substring(prepIndex + prep.length + 2)
            .trim();
        if (afterPrep.isNotEmpty) {
          // Remove any trailing numbers
          final cleanedAfterPrep = afterPrep
              .replaceAll(RegExp(r'\d+'), '')
              .trim();
          final textToMatch = cleanedAfterPrep.isNotEmpty
              ? cleanedAfterPrep
              : afterPrep;

          // Find best matching account
          final match = _findBestAccountMatch(textToMatch, accounts);
          if (match != null) return match;
        }
      }
    }

    // Strategy 2: Direct containment check
    for (final account in accounts) {
      final normalizedName = _normalizeArabic(account.name);
      if (normalizedText.contains(normalizedName)) {
        return account;
      }
    }

    return null;
  }

  /// Finds the best matching account from a text fragment.
  AccountModel? _findBestAccountMatch(
    String fragment,
    List<AccountModel> accounts,
  ) {
    AccountModel? bestMatch;
    int bestScore = 0;

    for (final account in accounts) {
      final normalizedName = _normalizeArabic(account.name);
      final normalizedFragment = _normalizeArabic(fragment);

      // Exact match
      if (normalizedFragment == normalizedName) return account;

      // Contains match
      if (normalizedFragment.contains(normalizedName) ||
          normalizedName.contains(normalizedFragment)) {
        final score = normalizedName.length;
        if (score > bestScore) {
          bestScore = score;
          bestMatch = account;
        }
      }

      // Word-level match
      final nameWords = normalizedName.split(RegExp(r'\s+'));
      final fragWords = normalizedFragment.split(RegExp(r'\s+'));
      int matchingWords = 0;
      for (final nw in nameWords) {
        if (fragWords.any((fw) => fw.contains(nw) || nw.contains(fw))) {
          matchingWords++;
        }
      }
      if (matchingWords > 0) {
        final score = matchingWords * 100 ~/ nameWords.length;
        if (score > bestScore) {
          bestScore = score;
          bestMatch = account;
        }
      }
    }

    return bestMatch;
  }

  String _normalizeArabic(String text) => ArabicText.normalize(text);

  String _arabicToWesternNumerals(String input) =>
      ArabicText.westernDigits(input);

  /// Disposes the speech engine.
  void dispose() {
    _onStatusChange = null;
    _speech.stop();
    _speech.cancel();
  }
}
