import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/month.dart';
import 'data/database.dart';
import 'data/repositories/alert_repository.dart';
import 'data/repositories/assignment_repository.dart';
import 'data/repositories/card_repository.dart';
import 'data/repositories/category_repository.dart';
import 'data/repositories/income_repository.dart';
import 'data/repositories/transaction_repository.dart';
import 'domain/models/models.dart';
import 'features/alerts/alert_notifier.dart';
import 'features/alerts/alert_service.dart';

/// Overridden in main() with the real database.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('databaseProvider not overridden'));

/// Overridden in main() with the platform notifier; defaults to no-op.
final alertNotifierProvider = Provider<AlertNotifier>((ref) => const NoopAlertNotifier());

final categoryRepoProvider = Provider((ref) => CategoryRepository(ref.watch(databaseProvider)));
final assignmentRepoProvider = Provider((ref) => AssignmentRepository(ref.watch(databaseProvider)));
final incomeRepoProvider = Provider((ref) => IncomeRepository(ref.watch(databaseProvider)));
final cardRepoProvider = Provider((ref) => CardRepository(ref.watch(databaseProvider)));
final transactionRepoProvider = Provider((ref) => TransactionRepository(ref.watch(databaseProvider)));
final alertRepoProvider = Provider((ref) => AlertRepository(ref.watch(databaseProvider)));

final alertServiceProvider = Provider(
  (ref) => AlertService(
    transactions: ref.watch(transactionRepoProvider),
    assignments: ref.watch(assignmentRepoProvider),
    income: ref.watch(incomeRepoProvider),
    cards: ref.watch(cardRepoProvider),
    categories: ref.watch(categoryRepoProvider),
    alerts: ref.watch(alertRepoProvider),
    notifier: ref.watch(alertNotifierProvider),
  ),
);

final categoriesProvider = StreamProvider<List<Category>>((ref) => ref.watch(categoryRepoProvider).watchAll());
final assignmentsProvider = StreamProvider<List<Assignment>>((ref) => ref.watch(assignmentRepoProvider).watchAll());
final incomeProvider = StreamProvider<List<IncomeEntry>>((ref) => ref.watch(incomeRepoProvider).watchAll());
final cardsProvider = StreamProvider<List<CreditCard>>((ref) => ref.watch(cardRepoProvider).watchAll());
final transactionsProvider =
    StreamProvider<List<Transaction>>((ref) => ref.watch(transactionRepoProvider).watchAll());
final alertsProvider = StreamProvider<List<AlertEvent>>((ref) => ref.watch(alertRepoProvider).watchAll());
final unseenAlertCountProvider = StreamProvider<int>((ref) => ref.watch(alertRepoProvider).watchUnseenCount());

class SelectedMonth extends Notifier<YearMonth> {
  @override
  YearMonth build() => YearMonth.now();
  void next() => state = state.next;
  void previous() => state = state.previous;
  void set(YearMonth m) => state = m;
}

final selectedMonthProvider = NotifierProvider<SelectedMonth, YearMonth>(SelectedMonth.new);

/// Lookup helpers for names in lists.
final categoryNamesProvider = Provider<Map<int, String>>((ref) {
  final cats = ref.watch(categoriesProvider).value ?? const [];
  return {for (final c in cats) c.id: c.name};
});

final cardNamesProvider = Provider<Map<int, String>>((ref) {
  final cards = ref.watch(cardsProvider).value ?? const [];
  return {for (final c in cards) c.id: c.name};
});
