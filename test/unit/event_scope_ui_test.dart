import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/domain/enums/transaction_enums.dart';
import 'package:vyavahaar/src/features/events/presentation/event_detail_screen.dart';

void main() {
  Widget wrapEventDetail({
    required Event event,
    List<TransactionEntry> entries = const [],
    Map<String, int> hostHistory = const {'received_paise': 210000, 'given_paise': 110000},
    Locale locale = const Locale('en'),
  }) {
    return ProviderScope(
      overrides: [
        eventDetailProvider.overrideWith((ref, id) => Stream.value(event)),
        entriesListProvider.overrideWith((ref, dir) => Stream.value(entries)),
        personHistoryStatsProvider.overrideWith((ref, id) => Stream.value(hostHistory)),
      ],
      child: MaterialApp(
        locale: locale,
        theme: AppTheme.lightTheme,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('hi'), Locale('en'), Locale('ur')],
        home: EventDetailScreen(eventId: event.id),
      ),
    );
  }

  group('EventScope UI Separation Tests', () {
    testWidgets(
      'Relative Event hides Guests, Tasks, People, Budget tabs & shows Shagun-only UX',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 11, 29);
        final event = Event(
          id: 'ev_rel',
          title: 'Anju Wedding',
          eventType: EventType.shaadi,
          eventDate: '2026-11-30',
          eventScope: EventScope.relative,
          hostPersonId: 'p_atul',
          hostPersonName: 'Atul Katiyan',
          attendingFamilyNote: 'Entire Family',
          budgetEstimatedPaise: 510000, // Planned Shagun ₹5,100
          createdAt: now,
          updatedAt: now,
          functions: [
            EventFunction(
              id: 'fn1',
              eventId: 'ev_rel',
              title: 'Baraat',
              functionDate: '2026-11-30',
              venue: 'Unnao',
              createdAt: now,
              updatedAt: now,
            ),
          ],
        );

        final entries = [
          TransactionEntry(
            id: 'ent1',
            personId: 'p_atul',
            personName: 'Atul Katiyan',
            eventId: 'ev_rel',
            direction: TransactionDirection.given,
            transactionType: TransactionType.cash,
            status: TransactionStatus.recorded,
            amountPaise: 210000, // ₹2,100
            transactionDate: '2026-11-29',
            createdAt: now,
            updatedAt: now,
          ),
        ];

        await tester.pumpWidget(wrapEventDetail(event: event, entries: entries));
        await tester.pumpAndSettle();

        // Exactly 4 focused tabs for Relative Event
        expect(find.byType(Tab), findsNWidgets(4));
        expect(find.text('Overview'), findsOneWidget);
        expect(find.text('Shagun (1)'), findsOneWidget);
        expect(find.text('Functions (1)'), findsOneWidget);
        expect(find.text('Notes & Alerts'), findsOneWidget);

        // Organizer tabs & clutter must be absent
        expect(find.textContaining('Guests'), findsNothing);
        expect(find.textContaining('Tasks'), findsNothing);
        expect(find.textContaining('People'), findsNothing);
        expect(find.textContaining('Budget'), findsNothing);
        expect(find.text('मेहमान व निमंत्रण'), findsNothing);
        expect(find.text('चेकलिस्ट (Tasks)'), findsNothing);

        // Shagun-giving CTA & summary cards + Reciprocal History present
        expect(find.text('+ Give Shagun / Gift'), findsOneWidget);
        expect(find.text('Shagun Given'), findsOneWidget);
        expect(find.text('Planned Shagun'), findsOneWidget);
        expect(find.text('Past Exchange History'), findsOneWidget);
        expect(find.text('Atul Katiyan'), findsOneWidget);

        // Switch to Shagun tab and confirm no Tent/Halwai budget categories exist
        await tester.tap(find.text('Shagun (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Open Budget Planner'), findsNothing);
        expect(find.textContaining('मद / श्रेणीवार खर्च'), findsNothing);
        expect(find.text('Atul Katiyan'), findsWidgets);
      },
    );

    testWidgets(
      'Our Family Event retains full 8 organizer tabs, Guests & Tasks',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 11, 29);
        final event = Event(
          id: 'ev_fam',
          title: 'Riya Wedding',
          eventType: EventType.shaadi,
          eventDate: '2026-12-12',
          eventScope: EventScope.ownFamily,
          budgetEstimatedPaise: 50000000,
          createdAt: now,
          updatedAt: now,
        );

        await tester.pumpWidget(wrapEventDetail(event: event));
        await tester.pumpAndSettle();

        expect(find.byType(Tab), findsNWidgets(8));
        expect(find.text('Guests (0)'), findsOneWidget);
        expect(find.text('Tasks (0/0)'), findsOneWidget);
        expect(find.text('Budget (0)'), findsOneWidget);
        expect(find.text('+ Guests (0)'), findsOneWidget);
        expect(find.text('+ Tasks (0/0)'), findsOneWidget);
        expect(find.text('चेकलिस्ट (Tasks)'), findsOneWidget);
        expect(find.text('मेहमान व निमंत्रण'), findsOneWidget);
      },
    );
  });
}
