import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/alerts/alerts_screen.dart';
import 'features/budget/budget_screen.dart';
import 'features/cards/cards_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/transactions/transaction_form.dart';
import 'features/transactions/transactions_screen.dart';
import 'providers.dart';
import 'theme/app_theme.dart';

class ZpendApp extends StatelessWidget {
  const ZpendApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'zpend',
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const HomeShell(),
      );
}

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  static const _titles = ['Dashboard', 'Expenses', 'Budget', 'Cards'];

  @override
  Widget build(BuildContext context) {
    void addExpense() => showTransactionForm(context);
    void addCard() => showCardForm(context, ref);
    final unseen = ref.watch(unseenAlertCountProvider).value ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          IconButton(
            tooltip: 'Alerts',
            icon: Badge(
              isLabelVisible: unseen > 0,
              label: Text('$unseen'),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AlertsScreen())),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onAddCard: addCard, onAddExpense: addExpense),
          const TransactionsScreen(),
          const BudgetScreen(),
          const CardsScreen(),
        ],
      ),
      floatingActionButton: _index == 3
          ? FloatingActionButton(
              tooltip: 'Add card',
              onPressed: addCard,
              child: const Icon(Icons.add_card),
            )
          : FloatingActionButton(
              tooltip: 'Add expense',
              onPressed: addExpense,
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Expenses',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.credit_card_outlined),
            selectedIcon: Icon(Icons.credit_card),
            label: 'Cards',
          ),
        ],
      ),
    );
  }
}
