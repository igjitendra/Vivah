import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import '../../../app/app_providers.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/entities/entities.dart';
import '../../budget/domain/budget_models.dart';
import '../../budget/presentation/budget_providers.dart';

/// Reactive stream of soft-archived ledger entries.
final archivedEntriesProvider = StreamProvider<List<TransactionEntry>>((ref) {
  return ref.watch(entriesRepositoryProvider).watchArchivedEntries();
});

/// Reactive stream of soft-archived family groups.
final archivedFamiliesProvider = StreamProvider<List<Family>>((ref) {
  return ref.watch(familiesRepositoryProvider).watchArchivedFamilies();
});

/// Reactive stream of soft-archived budget expenses.
final archivedBudgetExpensesProvider =
    StreamProvider<List<({BudgetExpense expense, DateTime? archivedAt})>>((ref) {
  return ref.watch(budgetRepositoryProvider).watchArchivedExpenses();
});

/// Reactive stream of soft-archived borrowed fund arrangements.
final archivedArrangementsProvider =
    StreamProvider<List<({FundArrangement arrangement, DateTime? archivedAt})>>((ref) {
  return ref.watch(budgetRepositoryProvider).watchArchivedArrangements();
});

/// Reactive stream of soft-archived reminders.
final archivedRemindersProvider =
    StreamProvider<List<({ReminderRow row, DateTime? archivedAt})>>((ref) {
  return ref.watch(databaseProvider).remindersDao.watchArchivedReminders();
});

/// Combined live count of all recoverable items in Archive.
final archivedTotalCountProvider = Provider<int>((ref) {
  final entries = ref.watch(archivedEntriesProvider).asData?.value.length ?? 0;
  final events = ref.watch(archivedEventsListProvider).asData?.value.length ?? 0;
  final people = ref.watch(archivedPeopleListProvider).asData?.value.length ?? 0;
  final families = ref.watch(archivedFamiliesProvider).asData?.value.length ?? 0;
  final expenses = ref.watch(archivedBudgetExpensesProvider).asData?.value.length ?? 0;
  final borrows = ref.watch(archivedArrangementsProvider).asData?.value.length ?? 0;
  final reminders = ref.watch(archivedRemindersProvider).asData?.value.length ?? 0;
  return entries + events + people + families + expenses + borrows + reminders;
});
