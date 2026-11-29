import 'dart:ffi';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/data/repositories/entries_repository.dart';
import 'package:vyavahaar/src/data/repositories/events_repository.dart';
import 'package:vyavahaar/src/data/repositories/families_repository.dart';
import 'package:vyavahaar/src/data/repositories/people_repository.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/domain/enums/transaction_enums.dart';
import 'package:vyavahaar/src/features/archive/presentation/archive_hub_screen.dart';
import 'package:vyavahaar/src/features/budget/data/budget_repository.dart';
import 'package:vyavahaar/src/features/budget/domain/budget_models.dart';
import 'package:vyavahaar/src/shared/widgets/profile_share_actions.dart';

void _configureLinuxSqlite() {
  open.overrideFor(OperatingSystem.linux, () {
    for (final path in [
      '/usr/lib/aarch64-linux-gnu/libsqlite3.so.0',
      '/usr/lib/x86_64-linux-gnu/libsqlite3.so.0',
      'libsqlite3.so.0',
      'libsqlite3.so',
    ]) {
      try {
        return DynamicLibrary.open(path);
      } catch (_) {}
    }
    return DynamicLibrary.process();
  });
}

void main() {
  late AppDatabase db;
  late DriftEntriesRepository entriesRepo;
  late DriftEventsRepository eventsRepo;
  late DriftPeopleRepository peopleRepo;
  late DriftFamiliesRepository familiesRepo;
  late DriftBudgetRepository budgetRepo;

  setUpAll(() {
    if (Platform.isLinux) _configureLinuxSqlite();
  });

  setUp(() {
    db = AppDatabase.inMemory();
    entriesRepo = DriftEntriesRepository(db);
    eventsRepo = DriftEventsRepository(db);
    peopleRepo = DriftPeopleRepository(db);
    familiesRepo = DriftFamiliesRepository(db);
    budgetRepo = DriftBudgetRepository(db, eventsRepo);
  });

  tearDown(() async {
    await db.close();
  });

  group('Archive & Recovery End-to-End Tests', () {
    test('Entries, People, Events, Families, Reminders, and Budget soft-delete and recover cleanly', () async {
      final now = DateTime(2026, 11, 29);

      // 1. Seed Family & Person & Event & Entry
      final fam = Family(id: 'fam1', name: 'Sharma Family', createdAt: now, updatedAt: now);
      await familiesRepo.createFamily(fam);

      final person = Person(
        id: 'p1',
        fullName: 'Ramesh Mama',
        familyId: 'fam1',
        createdAt: now,
        updatedAt: now,
      );
      await peopleRepo.createPerson(person);

      final event = Event(
        id: 'ev1',
        title: 'Anju Wedding',
        eventType: EventType.shaadi,
        eventDate: '2026-12-10',
        createdAt: now,
        updatedAt: now,
      );
      await eventsRepo.createEvent(event);

      final entry = TransactionEntry(
        id: 'ent1',
        personId: 'p1',
        eventId: 'ev1',
        direction: TransactionDirection.received,
        transactionType: TransactionType.cash,
        status: TransactionStatus.recorded,
        amountPaise: 110000,
        transactionDate: '2026-11-29',
        createdAt: now,
        updatedAt: now,
      );
      await entriesRepo.saveEntryWithItemsAtomic(entry: entry, items: const []);

      // 2. Seed Budget Category, Expense, Borrowed Fund & Reminder
      final cat = EventBudgetCategory(
        id: 'cat1',
        eventId: 'ev1',
        categoryName: 'Tent',
        estimatedAmountPaise: 500000,
        actualAmountPaise: 0,
        createdAt: now,
      );
      await eventsRepo.addBudgetCategory(cat);

      final exp = BudgetExpense(
        id: 'exp1',
        eventId: 'ev1',
        categoryId: 'cat1',
        categoryName: 'Tent',
        vendorName: 'Sharma Tent',
        title: 'Pandal Advance',
        agreedAmountPaise: 500000,
        paidAmountPaise: 200000,
        expenseDate: '2026-11-29',
        createdAt: now,
        updatedAt: now,
      );
      await budgetRepo.saveExpense(expense: exp);

      final borrow = FundArrangement(
        id: 'arr1',
        eventId: 'ev1',
        lenderName: 'Suresh Chacha',
        principalPaise: 300000,
        takenDate: '2026-11-28',
        createdAt: now,
        updatedAt: now,
      );
      await budgetRepo.saveFundArrangement(arrangement: borrow);

      await db.remindersDao.insertReminder(
        RemindersCompanion.insert(
          id: 'rem1',
          reminderDate: '2026-12-01',
          title: 'Call Tent House',
        ),
      );

      // Verify initial active state & budget spend
      expect((await entriesRepo.watchEntries().first).length, 1);
      expect((await budgetRepo.getDashboardSnapshot()).expenses.length, 1);
      expect((await db.remindersDao.watchAllReminders().first).length, 1);

      // 3. Soft-archive everything
      await entriesRepo.archiveEntry('ent1');
      await peopleRepo.archivePerson('p1');
      await eventsRepo.archiveEvent('ev1');
      await familiesRepo.archiveFamily('fam1');
      await budgetRepo.deleteExpense('exp1');
      await budgetRepo.deleteFundArrangement('arr1');
      await db.remindersDao.archiveReminder('rem1');

      // Active lists & totals must exclude archived items
      expect((await entriesRepo.watchEntries().first).length, 0);
      expect(await db.entriesDao.getTotalReceivedPaise(), 0);
      expect((await peopleRepo.getAllActivePeople()).length, 0);
      expect((await eventsRepo.getAllActiveEvents()).length, 0);
      expect((await familiesRepo.getAllActiveFamilies()).length, 0);
      expect((await db.remindersDao.watchAllReminders().first).length, 0);
      final snapAfterDelete = await budgetRepo.getDashboardSnapshot();
      expect(snapAfterDelete.expenses.length, 0);
      expect(snapAfterDelete.arrangements.length, 0);

      // Archived streams must contain all deleted records
      expect((await entriesRepo.watchArchivedEntries().first).length, 1);
      expect((await peopleRepo.watchArchivedPeople().first).length, 1);
      expect((await eventsRepo.watchArchivedEvents().first).length, 1);
      expect((await familiesRepo.watchArchivedFamilies().first).length, 1);
      expect((await budgetRepo.watchArchivedExpenses().first).length, 1);
      expect((await budgetRepo.watchArchivedArrangements().first).length, 1);
      expect((await db.remindersDao.watchArchivedReminders().first).length, 1);

      // 4. Recover Entry together with linked Person & Event + restore remaining types
      await entriesRepo.restoreEntry(
        'ent1',
        restoreLinkedPerson: true,
        restoreLinkedEvent: true,
      );
      await familiesRepo.restoreFamily('fam1');
      await budgetRepo.restoreExpense('exp1');
      await budgetRepo.restoreFundArrangement('arr1');
      await db.remindersDao.restoreReminder('rem1');

      expect((await entriesRepo.watchEntries().first).length, 1);
      expect(await db.entriesDao.getTotalReceivedPaise(), 110000);
      expect((await peopleRepo.getAllActivePeople()).length, 1);
      expect((await eventsRepo.getAllActiveEvents()).length, 1);
      expect((await familiesRepo.getAllActiveFamilies()).length, 1);
      expect((await db.remindersDao.watchAllReminders().first).length, 1);

      final snapAfterRestore = await budgetRepo.getDashboardSnapshot();
      expect(snapAfterRestore.expenses.length, 1);
      expect(snapAfterRestore.arrangements.length, 1);
      expect(snapAfterRestore.categories.first.actualAmountPaise, 200000);

      // 5. Permanent delete removes from Archive completely
      await db.remindersDao.archiveReminder('rem1');
      await db.remindersDao.permanentlyDeleteReminder('rem1');
      expect((await db.remindersDao.watchArchivedReminders().first).length, 0);
    });

    testWidgets('ArchiveHubScreen renders archived items, filters, and recovers in 1 tap', (tester) async {
      final now = DateTime(2026, 11, 29);
      await db.remindersDao.insertReminder(
        RemindersCompanion.insert(
          id: 'rem_w1',
          reminderDate: '2026-12-05',
          title: 'Shagun Envelope Prep',
        ),
      );
      await db.remindersDao.archiveReminder('rem_w1');

      await peopleRepo.createPerson(
        Person(
          id: 'p_w1',
          fullName: 'Mahesh Kaka',
          createdAt: now,
          updatedAt: now,
        ),
      );
      await peopleRepo.archivePerson('p_w1');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: AppTheme.lightTheme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('hi'), Locale('en'), Locale('ur')],
            home: const ArchiveHubScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Archive'), findsOneWidget);
      expect(find.text('Shagun Envelope Prep'), findsOneWidget);
      expect(find.text('Mahesh Kaka'), findsOneWidget);

      // Tap Recover on the first archived item
      await tester.tap(find.text('Recover').first);
      await tester.pumpAndSettle();

      // At most one remaining item in Archive list
      final remainingPeople = await peopleRepo.getAllActivePeople();
      final remainingRems = await db.remindersDao.watchAllReminders().first;
      expect(remainingPeople.length + remainingRems.length, 1);

      // Flush Drift stream-close zero-duration timers cleanly before test invariant check
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    });

    testWidgets('Bulk relatives share sheet renders all 4 clean share options', (tester) async {
      final now = DateTime(2026, 11, 29);
      final people = [
        Person(id: '1', fullName: 'Atul Katiyan', createdAt: now, updatedAt: now),
        Person(id: '2', fullName: 'Ramesh Mama', createdAt: now, updatedAt: now),
      ];

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          theme: AppTheme.lightTheme,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('hi'), Locale('en'), Locale('ur')],
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ProfileShareActions.showBulkRelativesShareSheet(context, people),
                child: const Text('OpenShare'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('OpenShare'));
      await tester.pumpAndSettle();

      expect(find.text('2 Selected'), findsOneWidget);
      expect(find.text('Share Contacts List (Text)'), findsOneWidget);
      expect(find.text('Share Shagun Summary (Text)'), findsOneWidget);
      expect(find.text('Export as vCard (.vcf)'), findsOneWidget);
      expect(find.text('Export as CSV'), findsOneWidget);
    });
  });
}
