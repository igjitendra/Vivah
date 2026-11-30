import 'dart:ffi' hide Size;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/data/database/database_module.dart';
import 'package:vyavahaar/src/data/repositories/entries_repository.dart';
import 'package:vyavahaar/src/data/repositories/events_repository.dart';
import 'package:vyavahaar/src/data/repositories/people_repository.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/domain/enums/transaction_enums.dart';
import 'package:vyavahaar/src/features/events/presentation/widgets/event_banner_widget.dart';
import 'package:vyavahaar/src/features/reports/services/pdf_service.dart';
import 'package:vyavahaar/src/features/security/presentation/app_lock_screen.dart';
import 'package:vyavahaar/src/features/tools/presentation/nauta_lookup_screen.dart';
import 'package:vyavahaar/src/features/tools/presentation/shagun_counter_screen.dart';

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
    return DynamicLibrary.open('libsqlite3.so');
  });
}

void main() {
  setUpAll(_configureLinuxSqlite);

  group('Schema v13: Event Banner & Gold/Silver Weight Persistence', () {
    test('persists Event.bannerImagePath and EntryItem gold/silver weightGrams cleanly', () async {
      final db = AppDatabase.inMemory();
      addTearDown(() async => db.close());

      final eventsRepo = DriftEventsRepository(db);
      final peopleRepo = DriftPeopleRepository(db);
      final entriesRepo = DriftEntriesRepository(db);
      final now = DateTime.utc(2026, 11, 30);

      final ev = Event(
        id: 'ev-banner-1',
        title: 'शुभ विवाह समारोह',
        eventType: EventType.shaadi,
        eventDate: '2026-12-15',
        bannerImagePath: '/tmp/sample_banner.jpg',
        createdAt: now,
        updatedAt: now,
      );
      await eventsRepo.createEvent(ev);

      final loadedEv = await eventsRepo.getEventById('ev-banner-1');
      expect(loadedEv, isNotNull);
      expect(loadedEv!.bannerImagePath, '/tmp/sample_banner.jpg');

      final person = Person(
        id: 'p-metal-1',
        fullName: 'कमला देवी',
        village: 'सीकर',
        createdAt: now,
        updatedAt: now,
      );
      await peopleRepo.createPerson(person);

      final entry = TransactionEntry(
        id: 'tx-metal-1',
        personId: 'p-metal-1',
        eventId: 'ev-banner-1',
        direction: TransactionDirection.received,
        transactionType: TransactionType.item,
        status: TransactionStatus.recorded,
        transactionDate: '2026-11-30',
        createdAt: now,
        updatedAt: now,
      );
      final item = EntryItem(
        id: 'item-metal-1',
        entryId: 'tx-metal-1',
        itemName: 'सोने की अंगूठी',
        quantity: 1,
        metalType: 'gold',
        weightGrams: 5.5,
        createdAt: now,
        updatedAt: now,
      );
      await entriesRepo.saveEntryWithItemsAtomic(entry: entry, items: [item]);

      final loadedEntry = await entriesRepo.getEntryById('tx-metal-1');
      expect(loadedEntry, isNotNull);
      expect(loadedEntry!.items.length, 1);
      expect(loadedEntry.items.first.metalType, 'gold');
      expect(loadedEntry.items.first.weightGrams, 5.5);
    });
  });

  group('EventBannerWidget Tests', () {
    testWidgets('shows large event name cover banner when no photo uploaded', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: EventBannerWidget(
                title: 'रोहन व प्रिया शुभ विवाह',
                eventType: EventType.shaadi,
                bannerImagePath: null,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('रोहन व प्रिया शुभ विवाह'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });
  });

  group('Tools, Security & Village PDF Tests', () {
    testWidgets('NautaLookupScreen renders separated Mila/Diya totals cleanly at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.inMemory();
      addTearDown(() async => db.close());

      final now = DateTime.utc(2026, 11, 30);
      final person = Person(
        id: 'p-nauta-1',
        fullName: 'हरिराम शर्मा',
        village: 'रामपुर',
        createdAt: now,
        updatedAt: now,
      );
      final entry = TransactionEntry(
        id: 'tx-nauta-1',
        personId: 'p-nauta-1',
        direction: TransactionDirection.received,
        transactionType: TransactionType.cash,
        status: TransactionStatus.recorded,
        amountPaise: 51000,
        transactionDate: '2026-11-15',
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            activePeopleListProvider.overrideWith((_) => Stream.value([person])),
            entriesListProvider.overrideWith(((_, __) => Stream.value([entry]))),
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
            home: const NautaLookupScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('हरिराम शर्मा'), findsOneWidget);
      expect(find.text('₹510'), findsWidgets);
      expect(find.text('Plan Return'), findsOneWidget);
    });

    testWidgets('ShagunCounterScreen saves quick ₹501 entry and updates session total at 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.inMemory();
      addTearDown(() async => db.close());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            activeEventsListProvider.overrideWith((_) => Stream.value(const [])),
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
            home: const ShagunCounterScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Disable auto-print switch so save completes cleanly without opening print sheet
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'महेश वर्मा');
      await tester.enterText(find.byType(TextField).at(1), 'सीकर');
      await tester.tap(find.text('₹501'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save & Next'));
      await tester.tap(find.text('Save & Next'));
      await tester.pumpAndSettle();

      expect(find.text('₹501'), findsWidgets);
      final entries = await tester.runAsync(
        () => DriftEntriesRepository(db).watchEntries().first,
      );
      expect(entries, isNotNull);
      expect(entries!.length, 1);
      expect(entries.first.amountPaise, 50100);
    });

    testWidgets('AppLockScreen keypad renders cleanly without overflow on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.inMemory();
      addTearDown(() async => db.close());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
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
            home: const AppLockScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('App Lock'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
    });

    test('PdfService.buildVillageRegisterPdfBytes generates valid non-empty PDF bytes', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final now = DateTime.utc(2026, 11, 30);
      final entries = [
        TransactionEntry(
          id: 'e1',
          personId: 'p1',
          personName: 'Ramesh',
          personAddress: 'Rampur',
          direction: TransactionDirection.received,
          transactionType: TransactionType.cash,
          status: TransactionStatus.recorded,
          amountPaise: 51000,
          transactionDate: '2026-11-30',
          createdAt: now,
          updatedAt: now,
        ),
      ];
      final bytes = await PdfService.buildVillageRegisterPdfBytes(
        entries: entries,
        title: 'Village Register',
        l10n: AppLocalizations(const Locale('en')),
      );
      expect(bytes.length, greaterThan(500));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });
  });
}
