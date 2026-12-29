import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/alerts/alerts_screen.dart';
import 'features/budget/budget_screen.dart';
import 'features/cards/cards_screen.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/transactions/transaction_form.dart';
import 'features/transactions/transactions_screen.dart';
import 'providers.dart';

class ZpendApp extends StatelessWidget {
  const ZpendApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'zpend',
        theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal), useMaterial3: true),
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal, brightness: Brightness.dark),
          useMaterial3: true,
        ),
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
  static const _screens = [DashboardScreen(), TransactionsScreen(), BudgetScreen(), CardsScreen()];

  @override
  Widget build(BuildContext context) {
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
      body: IndexedStack(index: _index, children: _screens),
      floatingActionButton: _index == 3
          ? FloatingActionButton(
              tooltip: 'Add card',
              onPressed: () => showCardForm(context, ref),
              child: const Icon(Icons.add_card),
            )
          : FloatingActionButton(
              tooltip: 'Add expense',
              onPressed: () => showTransactionForm(context),
              child: const Icon(Icons.add),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Expenses'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), label: 'Budget'),
          NavigationDestination(icon: Icon(Icons.credit_card_outlined), label: 'Cards'),
        ],
      ),
    );
  }
}
