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
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/features/dashboard/presentation/dashboard_screen.dart';
import 'package:vyavahaar/src/features/events/presentation/event_qr_scanner_screen.dart';
import 'package:vyavahaar/src/shared/navigation/floating_pill_tab_bar.dart';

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

  testWidgets(
    'FloatingPillTabBar renders 2+Center+2 navigation with raised Scan button at 360x780 without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      var selectedTab = -1;
      var centerTapped = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Stack(
              children: [
                const SizedBox.expand(),
                FloatingPillTabBar(
                  currentIndex: 0,
                  items: const [
                    TabItemData(
                      label: 'Home',
                      activeIcon: Icons.home,
                      inactiveIcon: Icons.home_outlined,
                      routePath: '/',
                    ),
                    TabItemData(
                      label: 'Bahi',
                      activeIcon: Icons.menu_book,
                      inactiveIcon: Icons.menu_book_outlined,
                      routePath: '/bahi',
                    ),
                    TabItemData(
                      label: 'People',
                      activeIcon: Icons.people,
                      inactiveIcon: Icons.people_outline,
                      routePath: '/people',
                    ),
                    TabItemData(
                      label: 'More',
                      activeIcon: Icons.grid_view_rounded,
                      inactiveIcon: Icons.grid_view_outlined,
                      routePath: '/more',
                    ),
                  ],
                  onTabSelected: (i) => selectedTab = i,
                  onCenterAction: () => centerTapped++,
                  centerIcon: Icons.qr_code_scanner_rounded,
                  centerTooltip: 'Scan QR',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Bahi'), findsOneWidget);
      expect(find.text('People'), findsOneWidget);
      expect(find.text('More'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
      await tester.pump();
      expect(centerTapped, 1);

      await tester.tap(find.text('People'));
      await tester.pump();
      expect(selectedTab, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'EventQrScannerScreen renders sleek 4-button dark dock (Gallery, Type code, Torch, Zoom) at 360x780',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = AppDatabase.inMemory();
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('en'),
            supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const EventQrScannerScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Scan'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('Type code'), findsOneWidget);
      expect(find.text('Torch'), findsOneWidget);
      expect(find.text('1×'), findsOneWidget);

      // Tap Zoom toggles 1× -> 2× cleanly
      await tester.tap(find.text('1×'));
      await tester.pump();
      expect(find.text('2×'), findsOneWidget);

      // Tap Type code opens manual paste bottom sheet cleanly
      await tester.tap(find.text('Type code'));
      await tester.pumpAndSettle();
      expect(find.text('Type or Paste QR Code'), findsOneWidget);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );

  testWidgets(
    'Modern DashboardScreen dark mode renders 4x2 Quick Actions, Hero card, Bahi Summary, and Health Banner with zero overflow',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = AppDatabase.inMemory();
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          entriesListProvider(null).overrideWith((_) => Stream.value(const [])),
          activeEventsListProvider.overrideWith((_) => Stream.value(const [])),
          familyProfileProvider.overrideWith((_) => Stream.value(const FamilyProfile())),
          liveDateProvider.overrideWith((_) => Stream.value(DateTime(2026, 12, 3))),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.darkTheme,
            locale: const Locale('en'),
            supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: DashboardScreen(
              summary: const DashboardSummary(
                totalReceivedPaise: 510000,
                totalGivenPaise: 210000,
                totalPlannedEntries: 1,
                totalEvents: 2,
                totalPeople: 12,
                totalEntries: 0,
              ),
              onNewEntry: () {},
              onNewEvent: () {},
              onNewPerson: () {},
              onOpenSettings: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
      expect(find.text('Scan QR'), findsOneWidget);
      expect(find.text('Counter'), findsOneWidget);
      expect(find.text('Nauta'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Bahi Summary'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Bahi Summary'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text("You're all caught up"),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text("You're all caught up"), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
      await db.close();
    },
  );
}
