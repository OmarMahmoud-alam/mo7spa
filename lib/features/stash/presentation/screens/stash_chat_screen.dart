import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/router/app_navigator.dart';
import 'package:mo7spa/core/services/voice_transaction_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/core/utils/locator.dart';
import 'package:mo7spa/features/accounting/accounts/data/repositories/account_repository.dart';
import 'package:mo7spa/features/accounting/categories/data/repositories/category_repository.dart';
import 'package:mo7spa/features/accounting/gameya/data/repositories/gameya_repository.dart';
import 'package:mo7spa/features/accounting/people/data/repositories/person_repository.dart';
import 'package:mo7spa/features/accounting/shared/data/services/accounting_service.dart';
import 'package:mo7spa/features/accounting/transactions/data/repositories/transaction_repository.dart';
import 'package:mo7spa/features/budgets/data/budget_repository.dart';
import 'package:mo7spa/features/stash/data/money_answerer.dart';
import 'package:mo7spa/features/stash/data/money_query_parser.dart';
import 'package:mo7spa/features/vault/data/vault_service.dart';
import 'package:mo7spa/features/vault/presentation/vault_gate_screen.dart';
import 'package:mo7spa/features/vault/presentation/widgets/vault_routes.dart';
import 'package:mo7spa/features/stash/data/models/stored_item_model.dart';
import 'package:mo7spa/features/stash/data/stash_command_parser.dart';
import 'package:mo7spa/features/stash/presentation/blocs/stash_cubit.dart';
import 'package:mo7spa/features/stash/presentation/screens/stash_items_screen.dart';
import 'package:mo7spa/features/stash/presentation/widgets/stash_text.dart';

class _Message {
  final bool fromUser;
  final String text;
  final List<StoredItemModel> items;
  final List<MoneyLine> lines;
  final String? actionLabel;
  final Future<void> Function()? action;

  /// The action opens another screen, so it stays available afterwards.
  final bool navigates;
  bool actionUsed = false;

  _Message.user(this.text)
    : fromUser = true,
      items = const [],
      lines = const [],
      actionLabel = null,
      action = null,
      navigates = false;

  _Message.bot(
    this.text, {
    this.items = const [],
    this.lines = const [],
    this.actionLabel,
    this.action,
    this.navigates = false,
  }) : fromUser = false;
}

/// "حاجاتي فين؟" — tell it where you put things, ask where they are.
/// Also answers questions about money ("صرفت كام الشهر ده؟") from the
/// accounting data. Works fully offline with [StashCommandParser] and
/// [MoneyQueryParser].
class StashChatScreen extends StatefulWidget {
  const StashChatScreen({super.key});

  @override
  State<StashChatScreen> createState() => _StashChatScreenState();
}

class _StashChatScreenState extends State<StashChatScreen> {
  static const _parser = StashCommandParser();
  static const _moneyParser = MoneyQueryParser();
  static const _examples = [
    'خزنت التابلت في الدولاب',
    'فين التابلت؟',
    'صرفت كام الشهر ده؟',
    'مين مديون لي؟',
  ];

  MoneyAnswerer? _moneyAnswerer;

  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _voice = VoiceTransactionService();
  final List<_Message> _messages = [];
  VoiceInputStatus _voiceStatus = VoiceInputStatus.idle;

  @override
  void dispose() {
    _voice.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send([String? text]) async {
    final value = (text ?? _input.text).trim();
    if (value.isEmpty) return;
    // Hidden entry: the secret phrase opens the vault and leaves no trace.
    if (locator.isRegistered<VaultService>() &&
        locator<VaultService>().matchesSecretPhrase(value)) {
      _input.clear();
      _openVault();
      return;
    }
    _input.clear();
    setState(() => _messages.add(_Message.user(value)));
    final reply = await _answer(value);
    if (!mounted) return;
    setState(() => _messages.add(reply));
    _scrollToEnd();
  }

  Future<_Message> _answer(String text) async {
    final cubit = context.read<StashCubit>();
    final now = DateTime.now();

    // Money questions first; stash commands are never claimed by the money
    // parser (see MoneyQueryParser), so they fall through to the stash flow.
    final answerer = _answererOrNull();
    if (answerer != null) {
      final money = _moneyParser.parse(text, names: answerer.names(), now: now);
      if (money != null) return _moneyReply(answerer.answer(money));
    }

    final intent = _parser.parse(text);

    switch (intent) {
      case StoreIntent(:final item, :final location):
        final (saved, previous) = await cubit.store(item, location);
        if (previous == null) {
          return _Message.bot(
            'تمام ✅ سجلت إن ${StashText.line(saved)}',
            actionLabel: 'تراجع',
            action: () => cubit.delete(saved.id),
          );
        }
        final moved = previous.location.trim() != saved.location.trim();
        return _Message.bot(
          moved
              ? 'غيرت المكان ✅ ${saved.name} دلوقتي ${StashText.where(saved.location)}\n(المكان القديم: ${previous.location})'
              : 'متسجل أصلاً: ${StashText.line(saved)} 👍',
          actionLabel: moved ? 'تراجع' : null,
          action: moved ? () => cubit.save(previous) : null,
        );

      case FindIntent(:final query):
        final found = cubit.search(query);
        if (found.isEmpty) {
          return _Message.bot(
            'مش لاقي حاجة اسمها "$query" 🤔\nلما تحطها في مكان قولّي مثلاً: "حطيت $query في الدرج"',
          );
        }
        final best = found.first;
        final others = found.skip(1).take(3).toList();
        final history = best.history.isEmpty
            ? ''
            : '\nالمكان اللي قبله: ${best.history.last}';
        return _Message.bot(
          '📍 ${StashText.line(best)}\nمتسجل ${StashText.ago(best.updatedAt, now)}$history'
          '${others.isEmpty ? '' : '\n\nممكن تقصد كمان:'}',
          items: others,
        );

      case ListLocationIntent(:final location):
        final found = cubit.inLocation(location);
        if (found.isEmpty) {
          return _Message.bot('مفيش حاجة متسجلة ${StashText.where(location)}');
        }
        return _Message.bot(
          '${StashText.where(location)} عندك ${found.length == 1 ? 'حاجة واحدة' : '${found.length} حاجات'}:',
          items: found,
        );

      case ListAllIntent():
        final all = cubit.state;
        if (all.isEmpty) {
          return _Message.bot('لسه مسجلتش أي حاجة.');
        }
        return _Message.bot(
          'عندك ${all.length} حاجة متسجلة${all.length > 8 ? '، دي آخر 8:' : ':'}',
          items: all.take(8).toList(),
          actionLabel: 'شوف الكل',
          action: _openItems,
        );

      case RemoveIntent(:final item):
        final found = cubit.search(item);
        if (found.isEmpty) {
          return _Message.bot('مش لاقي "$item" في حاجاتك.');
        }
        final target = found.first;
        await cubit.delete(target.id);
        return _Message.bot(
          'تمام 🗑️ شلت "${target.name}" من القائمة',
          actionLabel: 'تراجع',
          action: () => cubit.save(target),
        );

      case UnknownIntent():
        return _Message.bot(
          'مفهمتش قصدك 😅 جرّب تقول:\n'
          '• "حطيت المفاتيح في الدرج"\n'
          '• "فين المفاتيح؟" أو "بدور على المفاتيح"\n'
          '• "ايه اللي في الدولاب"\n'
          '• "خدت المفاتيح" عشان تشيلها\n'
          'ولو عايز تسأل عن فلوسك:\n'
          '• "صرفت كام الشهر ده؟" أو "معايا كام؟"\n'
          '• "مين مديون لي؟" أو "الجمعية فاضل فيها كام؟"\n'
          '• "فاضلي كام في ميزانية الأكل؟"',
        );
    }
  }

  MoneyAnswerer? _answererOrNull() {
    if (_moneyAnswerer != null) return _moneyAnswerer;
    if (!locator.isRegistered<TransactionRepository>() ||
        !locator.isRegistered<AccountingService>()) {
      return null;
    }
    return _moneyAnswerer = MoneyAnswerer(
      transactions: locator<TransactionRepository>(),
      accounts: locator<AccountRepository>(),
      categories: locator<CategoryRepository>(),
      people: locator<PersonRepository>(),
      gameyas: locator<GameyaRepository>(),
      accounting: locator<AccountingService>(),
      budgets: locator.isRegistered<BudgetRepository>()
          ? locator<BudgetRepository>()
          : null,
    );
  }

  _Message _moneyReply(MoneyAnswer a) {
    final open = switch (a.destination) {
      MoneyDestination.analysis => () => AppNavigator.analysis(context),
      MoneyDestination.accounts => () => AppNavigator.accounts(context),
      MoneyDestination.loans => () => AppNavigator.loans(context),
      MoneyDestination.people => () => AppNavigator.people(context),
      MoneyDestination.gameya => () => AppNavigator.gameya(context),
      MoneyDestination.budgets => () => AppNavigator.budgets(context),
      null => null,
    };
    return _Message.bot(
      a.text,
      lines: a.lines,
      actionLabel: open == null ? null : 'افتح التفاصيل',
      action: open,
      navigates: true,
    );
  }

  void _openVault() => Navigator.push(
    context,
    vaultRoute<void>('vault/gate', (_) => const VaultGateScreen()),
  );

  Future<void> _openItems() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<StashCubit>(),
          child: const StashItemsScreen(),
        ),
      ),
    );
  }

  Future<void> _toggleVoice() async {
    // Flip the button right away; the engine's own callbacks can lag.
    if (_voiceStatus == VoiceInputStatus.listening) {
      setState(() => _voiceStatus = VoiceInputStatus.idle);
      await _voice.stopListening();
      return;
    }
    _input.clear();
    setState(() => _voiceStatus = VoiceInputStatus.listening);
    await _voice.startListening(
      onResult: (text, isFinal) {
        if (!mounted) return;
        setState(() => _input.text = text);
        if (isFinal) {
          setState(() => _voiceStatus = VoiceInputStatus.idle);
          _send(text);
        }
      },
      onStatusChange: (status) {
        if (!mounted) return;
        setState(() => _voiceStatus = status);
        if (status == VoiceInputStatus.error) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(_voice.errorText)));
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = context.select((StashCubit c) => c.state.length);
    final listening = _voiceStatus == VoiceInputStatus.listening;

    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('حاجاتي فين؟'),
        actions: [
          IconButton(
            tooltip: 'الخزنة',
            onPressed: _openVault,
            icon: const Icon(Icons.lock_outline_rounded, size: 22),
          ),
          TextButton.icon(
            onPressed: _openItems,
            icon: const Icon(Icons.inventory_2_outlined, size: 20),
            label: Text('$count'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              children: [
                _Intro(onExample: _send),
                for (final m in _messages)
                  _Bubble(message: m, onChanged: () => setState(() {})),
              ],
            ),
          ),
          _InputBar(
            controller: _input,
            listening: listening,
            onSend: () => _send(),
            onMic: _toggleVoice,
          ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  final ValueChanged<String> onExample;
  const _Intro({required this.onExample});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: appColors.purple.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            Icons.inventory_2_rounded,
            color: appColors.purple,
            size: 32,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'قولّي حطيت إيه فين، وأنا أفتكرهولك',
          textAlign: TextAlign.center,
          style: TextStyles.font16BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'واسألني كمان عن فلوسك: مصاريفك ودخلك ورصيدك وسلفك 💰\nبالكتابة أو بالصوت 🎙️ — كله على موبايلك من غير نت',
          textAlign: TextAlign.center,
          style: TextStyles.font14BlackRegular.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in _StashChatScreenState._examples)
              ActionChip(label: Text(e), onPressed: () => onExample(e)),
          ],
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  final _Message message;
  final VoidCallback onChanged;

  const _Bubble({required this.message, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final m = message;
    final user = m.fromUser;
    final bg = user ? appColors.primary : appColors.cardBackground;
    final fg = user ? Colors.white : appColors.textPrimary;
    const r = Radius.circular(18);

    return Align(
      // In RTL, start = right: the user's own messages sit on the right.
      alignment: user
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.centerEnd,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: bg,
          border: user ? null : Border.all(color: appColors.border),
          borderRadius: BorderRadiusDirectional.only(
            topStart: r,
            topEnd: r,
            bottomStart: user ? const Radius.circular(4) : r,
            bottomEnd: user ? r : const Radius.circular(4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              m.text,
              style: TextStyles.font14BlackMedium.copyWith(
                color: fg,
                height: 1.5,
              ),
            ),
            for (final l in m.lines)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        l.label,
                        style: TextStyles.font14BlackMedium.copyWith(color: fg),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      l.value,
                      textDirection: TextDirection.ltr,
                      style: TextStyles.font14BlackBold.copyWith(color: fg),
                    ),
                  ],
                ),
              ),
            for (final i in m.items)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.place_outlined,
                      size: 16,
                      color: appColors.purple,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        StashText.line(i),
                        style: TextStyles.font14BlackBold.copyWith(color: fg),
                      ),
                    ),
                  ],
                ),
              ),
            if (m.action != null && !m.actionUsed)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () async {
                    final isNavigation =
                        m.navigates || m.actionLabel == 'شوف الكل';
                    await m.action!();
                    if (!isNavigation) {
                      m.actionUsed = true;
                      onChanged();
                    }
                  },
                  child: Text(m.actionLabel ?? ''),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  final TextEditingController controller;
  final bool listening;
  final VoidCallback onSend;
  final VoidCallback onMic;

  const _InputBar({
    required this.controller,
    required this.listening,
    required this.onSend,
    required this.onMic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: appColors.cardBackground,
        border: Border(top: BorderSide(color: appColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: listening ? 'بسمعك…' : 'حطيت إيه فين؟ أو صرفت كام؟',
                  fillColor: appColors.scaffoldBackground,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: appColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: appColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(color: appColors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: listening ? appColors.error : appColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'بالصوت',
                onPressed: onMic,
                icon: Icon(
                  listening ? Icons.stop_rounded : Icons.mic_rounded,
                  color: listening ? Colors.white : appColors.primary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: appColors.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                tooltip: 'إرسال',
                onPressed: onSend,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
