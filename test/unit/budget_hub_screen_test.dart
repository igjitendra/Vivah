import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/domain/enums/transaction_enums.dart';
import 'package:vyavahaar/src/features/budget/domain/budget_models.dart';
import 'package:vyavahaar/src/features/budget/presentation/budget_hub_screen.dart';
import 'package:vyavahaar/src/features/budget/presentation/budget_providers.dart';

void main() {
  Widget wrapBudgetHub({
    required BudgetDashboardSnapshot snapshot,
    Locale locale = const Locale('en'),
  }) {
    return ProviderScope(
      overrides: [
        budgetDashboardProvider.overrideWith((_) => Stream.value(snapshot)),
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
        home: const BudgetHubScreen(),
      ),
    );
  }

  group('BudgetHubScreen Redesign Tests', () {
    testWidgets(
      'renders cleanly on narrow phone width without clipped tabs or form labels',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 11, 29);
        final snapshot = BudgetDashboardSnapshot(
          events: [
            Event(
              id: 'ev1',
              title: 'Shaadi',
              eventType: EventType.shaadi,
              eventDate: '2026-12-20',
              createdAt: now,
              updatedAt: now,
            ),
          ],
          arrangements: [
            FundArrangement(
              id: 'arr1',
              eventId: 'ev1',
              lenderName: 'Ramesh Chacha',
              principalPaise: 3000000, // ₹30,000
              takenDate: '2026-11-28',
              createdAt: now,
              updatedAt: now,
            ),
          ],
        );

        await tester.pumpWidget(wrapBudgetHub(snapshot: snapshot));
        await tester.pumpAndSettle();

        // All 4 tabs fit cleanly in the segmented bar
        expect(find.text('Overview'), findsOneWidget);
        expect(find.text('Categories'), findsWidgets);
        expect(find.text('Payees'), findsOneWidget);
        expect(find.text('Borrowed'), findsWidgets);

        // Actionable prompt when planned budget is ₹0
        expect(find.text('Set Budget'), findsOneWidget);

        // Clean display labels instead of form labels or filter chip text
        expect(find.text('1 active'), findsOneWidget);
        expect(find.textContaining('Pending Only'), findsNothing);
        expect(find.textContaining('(₹) *'), findsNothing);
        expect(find.text('Add Borrowed'), findsOneWidget);

        // Switch across all tabs cleanly without ParentDataWidget or overflow errors
        await tester.tap(find.text('Categories').first);
        await tester.pumpAndSettle();
        expect(find.textContaining('add expenses'), findsOneWidget);

        await tester.tap(find.text('Payees'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Vendor balances'), findsOneWidget);

        await tester.tap(find.text('Borrowed').first);
        await tester.pumpAndSettle();
        expect(find.text('Ramesh Chacha'), findsOneWidget);
      },
    );

    testWidgets(
      'displays budget utilization, categories, recent expenses, and Hindi labels cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 11, 29);
        final snapshot = BudgetDashboardSnapshot(
          events: [
            Event(
              id: 'ev1',
              title: 'शादी समारोह',
              eventType: EventType.shaadi,
              eventDate: '2026-12-20',
              createdAt: now,
              updatedAt: now,
            ),
          ],
          categories: [
            EventBudgetCategory(
              id: 'cat1',
              eventId: 'ev1',
              categoryName: 'खान-पान व हलवाई',
              estimatedAmountPaise: 10000000, // ₹1,00,000
              actualAmountPaise: 4000000, // ₹40,000
              createdAt: now,
            ),
          ],
          expenses: [
            BudgetExpense(
              id: 'exp1',
              eventId: 'ev1',
              categoryId: 'cat1',
              categoryName: 'खान-पान व हलवाई',
              vendorName: 'रामू हलवाई',
              title: 'एडवांस बुकिंग',
              agreedAmountPaise: 8000000, // ₹80,000
              paidAmountPaise: 4000000, // ₹40,000
              expenseDate: '2026-11-28',
              createdAt: now,
              updatedAt: now,
            ),
          ],
        );

        await tester.pumpWidget(
          wrapBudgetHub(snapshot: snapshot, locale: const Locale('hi')),
        );
        await tester.pumpAndSettle();

        expect(find.text('40%'), findsOneWidget);
        expect(find.text('खान-पान व हलवाई'), findsOneWidget);
        expect(find.text('हाल के खर्च'), findsOneWidget);
        expect(find.text('रामू हलवाई • एडवांस बुकिंग'), findsOneWidget);

        // Payees tab uses concise "तय सौदा" instead of "कुल तय सौदा (₹ ऐच्छिक)"
        await tester.tap(find.text('किसको दिया'));
        await tester.pumpAndSettle();
        expect(find.text('तय सौदा'), findsOneWidget);
      },
    );
  });
}
