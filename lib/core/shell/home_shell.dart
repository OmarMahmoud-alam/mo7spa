import 'package:flutter/material.dart';
import 'package:mo7spa/features/goals/presentation/screens/goal_details_screen.dart';
import 'package:mo7spa/core/services/reminder_notification_service.dart';
import 'package:mo7spa/core/style/app_theme.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_dashboard_screen.dart';
import 'package:mo7spa/features/accounting/shared/presentation/screens/accounting_settings_screen.dart';
import 'package:mo7spa/features/accounting/transactions/presentation/screens/all_transactions_screen.dart';
import 'package:mo7spa/features/reminders/presentation/screens/reminders_screen.dart';
import 'package:mo7spa/features/stash/presentation/screens/stash_chat_screen.dart';

/// Tabs of the home shell, in display order.
enum HomeTab { home, transactions, reminders, stash, more }

/// Main app frame: bottom navigation over the top-level screens.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  /// Switches the visible tab from anywhere below the shell.
  static void select(BuildContext context, HomeTab tab) {
    context.findAncestorStateOfType<_HomeShellState>()?._select(tab);
  }

  /// Tab to open from outside the widget tree (app shortcuts, deep links).
  static final ValueNotifier<HomeTab?> requested = ValueNotifier(null);

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  HomeTab _tab = HomeTab.home;

  // Tabs are built the first time they're opened, then kept alive.
  final Set<HomeTab> _opened = {HomeTab.home};

  @override
  void initState() {
    super.initState();
    ReminderNotificationService.tapped.addListener(_openReminders);
    HomeShell.requested.addListener(_onRequested);
    ReminderNotificationService.goalOpened.addListener(_openGoal);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openGoal());
    if (ReminderNotificationService.tapped.value > 0) {
      _tab = HomeTab.reminders;
      _opened.add(_tab);
    }
    _onRequested();
  }

  @override
  void dispose() {
    ReminderNotificationService.tapped.removeListener(_openReminders);
    HomeShell.requested.removeListener(_onRequested);
    ReminderNotificationService.goalOpened.removeListener(_openGoal);
    super.dispose();
  }

  void _openGoal() {
    final id = ReminderNotificationService.goalOpened.value;
    if (id == null || !mounted) return;
    ReminderNotificationService.goalOpened.value = null;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => GoalDetailsScreen(goalId: id)),
    );
  }

  void _openReminders() => _select(HomeTab.reminders);

  void _onRequested() {
    final tab = HomeShell.requested.value;
    if (tab == null) return;
    HomeShell.requested.value = null;
    if (mounted) {
      if (_tab == tab) return;
      setState(() {
        _tab = tab;
        _opened.add(tab);
      });
    }
  }

  void _select(HomeTab tab) {
    if (_tab == tab) return;
    setState(() {
      _tab = tab;
      _opened.add(tab);
    });
  }

  Widget _screen(HomeTab tab) {
    switch (tab) {
      case HomeTab.home:
        return const AccountingDashboardScreen();
      case HomeTab.transactions:
        return const AllTransactionsScreen();
      case HomeTab.reminders:
        return const RemindersScreen();
      case HomeTab.stash:
        return const StashChatScreen();
      case HomeTab.more:
        return const AccountingSettingsScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _tab == HomeTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(HomeTab.home);
      },
      child: Scaffold(
        backgroundColor: appColors.scaffoldBackground,
        body: IndexedStack(
          index: _tab.index,
          children: [
            for (final tab in HomeTab.values)
              _opened.contains(tab) ? _screen(tab) : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: appColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: _tab.index,
            onDestinationSelected: (i) => _select(HomeTab.values[i]),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'الرئيسية',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long_rounded),
                label: 'المعاملات',
              ),
              NavigationDestination(
                icon: Icon(Icons.notifications_none_rounded),
                selectedIcon: Icon(Icons.notifications_rounded),
                label: 'التذكيرات',
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2_rounded),
                label: 'حاجاتي',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'المزيد',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
