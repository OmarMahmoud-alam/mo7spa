import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/gameya/data/models/gameya_model.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/accounts/data/models/account_model.dart';
import 'package:uuid/uuid.dart';

class GameyaScreen extends StatefulWidget {
  const GameyaScreen({super.key});

  @override
  State<GameyaScreen> createState() => _GameyaScreenState();
}

class _GameyaScreenState extends State<GameyaScreen> {
  @override
  void initState() {
    super.initState();
    context.read<GameyaBloc>().add(LoadGameyas());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appColors.scaffoldBackground,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          "الجمعيات",
          style: TextStyles.font18BlackBold.copyWith(
            color: appColors.textPrimary,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: appColors.cardBackground,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: appColors.shadow.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: appColors.textPrimary,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showGameyaDialog(context),
        backgroundColor: appColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: Text(
          'جمعية جديدة',
          style: TextStyles.font14BlackBold.copyWith(color: Colors.white),
        ),
      ),
      body: BlocBuilder<GameyaBloc, GameyaState>(
        builder: (context, state) {
          if (state is GameyaLoading) {
            return Center(
              child: CircularProgressIndicator(color: appColors.primary),
            );
          }

          if (state is GameyaLoaded) {
            if (state.gameyas.isEmpty) {
              return _buildEmptyState();
            }

            return ListView.separated(
              padding: const EdgeInsets.all(16),
              physics: const BouncingScrollPhysics(),
              itemCount: state.gameyas.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final gameya = state.gameyas[index];
                final paidCount = state.paidMonthsCount[gameya.id] ?? 0;
                return _buildGameyaCard(context, gameya, paidCount);
              },
            );
          }

          if (state is GameyaError) {
            return Center(
              child: Text(
                state.message,
                style: TextStyles.font14BlackMedium.copyWith(
                  color: appColors.error,
                ),
              ),
            );
          }

          return const SizedBox();
        },
      ),
    );
  }

  Widget _buildGameyaCard(
    BuildContext context,
    GameyaModel gameya,
    int paidCount,
  ) {
    final progress = gameya.durationMonths > 0
        ? paidCount / gameya.durationMonths
        : 0.0;
    final totalAmount = gameya.totalAmount / 100.0;
    final monthlyPayment = gameya.monthlyPayment / 100.0;
    final remaining = gameya.durationMonths - paidCount;

    final color = appColors.primary;

    return GestureDetector(
      onTap: () => _showPaymentDialog(context, gameya),
      onLongPress: () => _showOptionsSheet(context, gameya),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: appColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: appColors.shadow.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.groups_rounded, color: color, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        gameya.name,
                        style: TextStyles.font14BlackBold.copyWith(
                          color: appColors.textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'اضغط لدفع الشهر التالي',
                        style: TextStyles.font12BlackLight.copyWith(
                          color: appColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (gameya.myTurn != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: appColors.success.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'دوري: ${gameya.myTurn}',
                      style: TextStyles.font12BlackBold.copyWith(
                        color: appColors.success,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Progress Bar
            Container(
              height: 8,
              width: double.infinity,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: progress.clamp(0, 1).toDouble(),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color, color.withOpacity(0.7)],
                    ),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Amount Details
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildAmountDetail(
                  "الإجمالي",
                  NumberFormat('#,##0', 'en').format(totalAmount),
                  appColors.textSecondary,
                ),
                _buildAmountDetail(
                  "الشهري",
                  NumberFormat('#,##0', 'en').format(monthlyPayment),
                  color,
                ),
                _buildAmountDetail(
                  "المتبقي",
                  '$remaining شهر',
                  remaining == 0 ? appColors.success : appColors.error,
                ),
              ],
            ),

            // Show income button if it's my turn and not received yet
            if (gameya.myTurn != null &&
                gameya.receivedAmount == null &&
                paidCount >= (gameya.myTurn! - 1)) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _showIncomeDialog(context, gameya),
                  icon: const Icon(
                    Icons.celebration_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  label: Text(
                    'استلام الجمعية',
                    style: TextStyles.font14BlackBold.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appColors.success,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],

            // Show received badge
            if (gameya.receivedAmount != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: appColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: appColors.success,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'تم الاستلام: ${NumberFormat('#,##0', 'en').format(gameya.receivedAmount! / 100)} ج.م',
                      style: TextStyles.font12BlackBold.copyWith(
                        color: appColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAmountDetail(String label, String amount, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          label,
          style: TextStyles.font12BlackLight.copyWith(
            color: appColors.textSecondary,
          ),
        ),
        const SizedBox(height: 4),
        Text(amount, style: TextStyles.font14BlackBold.copyWith(color: color)),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: appColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.groups_outlined,
                size: 56,
                color: appColors.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "لا توجد جمعيات",
              style: TextStyles.font18BlackBold.copyWith(
                color: appColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "ابدأ بإضافة جمعيتك الأولى",
              style: TextStyles.font14BlackMedium.copyWith(
                color: appColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  void _showPaymentDialog(BuildContext context, GameyaModel gameya) {
    DateTime selectedDate = DateTime.now();
    String? selectedAccountId;

    final accounts = context.read<AccountsBloc>().getAll();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: appColors.cardBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'دفع شهر جديد',
                    style: TextStyles.font18BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'المبلغ: ${NumberFormat('#,##0', 'en').format(gameya.monthlyPayment / 100)} ج.م',
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.primary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Date Picker
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setStateSheet(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: appColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: appColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            color: appColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            DateFormat(
                              'dd MMM yyyy',
                              'ar',
                            ).format(selectedDate),
                            style: TextStyles.font14BlackMedium.copyWith(
                              color: appColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Account Dropdown
                  _buildAccountDropdown(
                    accounts,
                    selectedAccountId,
                    'من حساب',
                    (val) => setStateSheet(() => selectedAccountId = val),
                  ),
                  const SizedBox(height: 24),

                  // Pay Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedAccountId == null
                          ? null
                          : () {
                              context.read<GameyaBloc>().add(
                                PayGameyaMonth(
                                  gameyaId: gameya.id,
                                  paymentDate: selectedDate,
                                  accountId: selectedAccountId!,
                                ),
                              );
                              Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: appColors.primary,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'تأكيد الدفع',
                        style: TextStyles.font14BlackBold.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showIncomeDialog(BuildContext context, GameyaModel gameya) {
    final amountController = TextEditingController(
      text: (gameya.totalAmount / 100).toStringAsFixed(0),
    );
    DateTime selectedDate = DateTime.now();
    String? selectedAccountId;

    final accounts = context.read<AccountsBloc>().getAll();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateSheet) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: appColors.cardBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: appColors.grey,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'استلام الجمعية',
                    style: TextStyles.font18BlackBold.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Amount Field
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'المبلغ المستلم',
                      prefixIcon: Icon(
                        Icons.attach_money,
                        color: appColors.primary,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Date Picker
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setStateSheet(() => selectedDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: appColors.scaffoldBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: appColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            color: appColors.primary,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            DateFormat(
                              'dd MMM yyyy',
                              'ar',
                            ).format(selectedDate),
                            style: TextStyles.font14BlackMedium.copyWith(
                              color: appColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Account Dropdown
                  _buildAccountDropdown(
                    accounts,
                    selectedAccountId,
                    'إلى حساب',
                    (val) => setStateSheet(() => selectedAccountId = val),
                  ),
                  const SizedBox(height: 24),

                  // Confirm Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedAccountId == null
                          ? null
                          : () {
                              final amount =
                                  (double.tryParse(amountController.text) ??
                                      0) *
                                  100;
                              context.read<GameyaBloc>().add(
                                RecordGameyaIncome(
                                  gameyaId: gameya.id,
                                  amount: amount.toInt(),
                                  receivedDate: selectedDate,
                                  accountId: selectedAccountId!,
                                ),
                              );
                              Navigator.pop(context);
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: appColors.success,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'تأكيد الاستلام',
                        style: TextStyles.font14BlackBold.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showGameyaDialog(BuildContext context, {GameyaModel? gameya}) {
    final nameController = TextEditingController(text: gameya?.name ?? '');
    final totalController = TextEditingController(
      text: gameya != null ? (gameya.totalAmount / 100).toStringAsFixed(0) : '',
    );
    final durationController = TextEditingController(
      text: gameya?.durationMonths.toString() ?? '',
    );
    int? myTurn = gameya?.myTurn;
    DateTime startDate = gameya?.startDate ?? DateTime.now();
    String? selectedAccountId = gameya?.accountId;

    final accounts = context.read<AccountsBloc>().getAll();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (mycontext, setStateSheet) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                24,
                24,
                24,
                MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.85,
              ),
              decoration: BoxDecoration(
                color: appColors.cardBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: appColors.grey,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      gameya == null ? 'جمعية جديدة' : 'تعديل الجمعية',
                      style: TextStyles.font18BlackBold.copyWith(
                        color: appColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Name
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        labelText: 'اسم الجمعية',
                        prefixIcon: Icon(
                          Icons.groups,
                          color: appColors.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Total Amount
                    TextField(
                      controller: totalController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'المبلغ الإجمالي',
                        prefixIcon: Icon(
                          Icons.attach_money,
                          color: appColors.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Duration
                    TextField(
                      controller: durationController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'عدد الشهور',
                        prefixIcon: Icon(
                          Icons.calendar_month,
                          color: appColors.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // My Turn (Optional)
                    TextField(
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'دوري (اختياري)',
                        hintText: 'اتركه فارغ إذا نص دور',
                        prefixIcon: Icon(
                          Icons.person,
                          color: appColors.primary,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      controller: TextEditingController(
                        text: myTurn?.toString() ?? '',
                      ),
                      onChanged: (val) {
                        myTurn = int.tryParse(val);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Start Date
                    GestureDetector(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: startDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now().add(
                            const Duration(days: 365),
                          ),
                        );
                        if (picked != null) {
                          setStateSheet(() => startDate = picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: appColors.scaffoldBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: appColors.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: appColors.primary,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'تاريخ البدء: ${DateFormat('dd MMM yyyy', 'ar').format(startDate)}',
                              style: TextStyles.font14BlackMedium.copyWith(
                                color: appColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Account Dropdown
                    _buildAccountDropdown(
                      accounts,
                      selectedAccountId,
                      'حساب الدفع الافتراضي',
                      (val) => setStateSheet(() => selectedAccountId = val),
                    ),
                    const SizedBox(height: 24),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          final name = nameController.text.trim();
                          final totalAmount =
                              (double.tryParse(totalController.text) ?? 0) *
                              100;
                          final duration =
                              int.tryParse(durationController.text) ?? 0;

                          if (name.isEmpty ||
                              totalAmount <= 0 ||
                              duration <= 0) {
                            return;
                          }

                          final newGameya = GameyaModel(
                            id: gameya?.id ?? const Uuid().v4(),
                            name: name,
                            totalAmount: totalAmount.toInt(),
                            durationMonths: duration,
                            startDate: startDate,
                            createdAt: gameya?.createdAt ?? DateTime.now(),
                            myTurn: myTurn,
                            accountId: selectedAccountId,
                            isActive: true,
                          );

                          if (gameya == null) {
                            context.read<GameyaBloc>().add(
                              AddGameya(newGameya),
                            );
                          } else {
                            context.read<GameyaBloc>().add(
                              UpdateGameya(newGameya),
                            );
                          }
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: appColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          gameya == null ? 'إضافة' : 'حفظ التغييرات',
                          style: TextStyles.font14BlackBold.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showOptionsSheet(BuildContext context, GameyaModel gameya) {
    showModalBottomSheet(
      context: context,
      backgroundColor: appColors.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.edit, color: appColors.primary),
                title: Text(
                  'تعديل',
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _showGameyaDialog(context, gameya: gameya);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete, color: appColors.error),
                title: Text(
                  'حذف',
                  style: TextStyles.font14BlackMedium.copyWith(
                    color: appColors.error,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _confirmDelete(context, gameya);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmDelete(BuildContext context, GameyaModel gameya) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text(
            'حذف الجمعية',
            style: TextStyles.font18BlackBold.copyWith(
              color: appColors.textPrimary,
            ),
          ),
          content: Text(
            'هل أنت متأكد من حذف "${gameya.name}"؟\nسيتم حذف جميع الدفعات المرتبطة.',
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () {
                context.read<GameyaBloc>().add(DeleteGameya(gameya.id));
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: appColors.error),
              child: Text('حذف', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAccountDropdown(
    List<AccountModel> accounts,
    String? selectedValue,
    String label,
    Function(String?) onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: appColors.scaffoldBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: appColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedValue,
          isExpanded: true,
          hint: Text(
            label,
            style: TextStyles.font14BlackMedium.copyWith(
              color: appColors.textSecondary,
            ),
          ),
          dropdownColor: appColors.cardBackground,
          items: accounts.map((account) {
            return DropdownMenuItem<String>(
              value: account.id,
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: Color(account.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    account.name,
                    style: TextStyles.font14BlackMedium.copyWith(
                      color: appColors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
