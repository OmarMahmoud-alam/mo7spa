import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/core/style/font_styles.dart';
import 'package:mo7spa/features/accounting/accounts/presentation/blocs/accounts_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/blocs/gameya_bloc.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_card.dart';
import 'package:mo7spa/features/accounting/gameya/presentation/widgets/gameya_form_bottom_sheet.dart';

class GameyaScreen extends StatefulWidget {
  const GameyaScreen({super.key});

  @override
  State<GameyaScreen> createState() => _GameyaScreenState();
}

class _GameyaScreenState extends State<GameyaScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh data when screen opens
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
        onPressed: () => _showAddGameyaDialog(context),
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
                return GameyaCard(gameya: gameya, paidCount: paidCount);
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

  void _showAddGameyaDialog(BuildContext context) {
    final gameyaBloc = context.read<GameyaBloc>();
    final accountsBloc = context.read<AccountsBloc>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: gameyaBloc),
          BlocProvider.value(value: accountsBloc),
        ],
        child: const GameyaFormBottomSheet(),
      ),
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
}
