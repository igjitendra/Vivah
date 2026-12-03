import 'dart:ffi' hide Size;

import 'package:drift/drift.dart' as drift;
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
  _configureLinuxSqlite();
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('Dashboard Quick Actions open direct tool sheets and direct creation tools at 360x780 without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = AppDatabase.inMemory();
    addTearDown(() async => db.close());

    var newPersonTapped = 0;
    var viewAllPeopleTapped = 0;
    var settingsTapped = 0;
    var reportsTapped = 0;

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
          theme: AppTheme.lightTheme,
          locale: const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: DashboardScreen(
            summary: DashboardSummary.empty(),
            onNewEntry: () {},
            onNewEvent: () {},
            onNewPerson: () => newPersonTapped++,
            onViewAllPeople: () => viewAllPeopleTapped++,
            onOpenSettings: () => settingsTapped++,
            onOpenReports: () => reportsTapped++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. New Person tile triggers onNewPerson directly, not onViewAllPeople tab
    final newPersonTile = find.text('New Person');
    await tester.ensureVisible(newPersonTile);
    await tester.tap(newPersonTile);
    await tester.pumpAndSettle();
    expect(newPersonTapped, 1);
    expect(viewAllPeopleTapped, 0);

    // 2. PDF / CSV tile opens Quick Export modal sheet directly (not generic /reports)
    final pdfCsvTile = find.text('PDF / CSV');
    await tester.ensureVisible(pdfCsvTile);
    await tester.tap(pdfCsvTile);
    await tester.pumpAndSettle();
    expect(find.text('Export & Print'), findsOneWidget);
    expect(find.text('Full Bahi PDF'), findsOneWidget);
    expect(reportsTapped, 0);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // 3. Backup tile opens Quick Backup & Restore modal sheet directly (not generic /settings)
    final backupTile = find.text('Backup');
    await tester.ensureVisible(backupTile);
    await tester.tap(backupTile);
    await tester.pumpAndSettle();
    expect(find.text('Backup & Restore'), findsOneWidget);
    expect(find.text('Encrypted Backup'), findsOneWidget);
    expect(settingsTapped, 0);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // 4. View All opens Quick Tools launcher sheet (not desktop ShortcutsSheet)
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 400));
    await tester.pumpAndSettle();
    final viewAllBtn = find.text('View All');
    await tester.ensureVisible(viewAllBtn);
    await tester.tap(viewAllBtn);
    await tester.pumpAndSettle();
    expect(find.text('Quick Tools'), findsOneWidget);
    expect(find.text('Shagun Counter'), findsOneWidget);
    expect(find.text('Shagun Lookup'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);

    // Clean unmount past Drift 0ms StreamQueryStore timer
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
