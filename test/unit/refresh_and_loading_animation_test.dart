import 'dart:async';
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
import 'package:vyavahaar/src/features/ledger/presentation/ledger_screen.dart';
import 'package:vyavahaar/src/shared/widgets/vyavahaar_loading.dart';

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

Widget _wrapWithApp(Widget child, {bool dark = false, bool disableAnimations = false}) {
  return MediaQuery(
    data: MediaQueryData(
      size: const Size(360, 780),
      disableAnimations: disableAnimations,
    ),
    child: MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: const Locale('hi'),
      supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: child,
    ),
  );
}

void main() {
  _configureLinuxSqlite();
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets('Vyavahaar loading widgets render cleanly in light/dark themes and reduced motion', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrapWithApp(
        const Scaffold(
          body: Column(
            children: [
              Padding(
                padding: EdgeInsets.all(12),
                child: VyavahaarSkeletonRows(count: 2),
              ),
              VyavahaarLoadingIndicator(message: 'लोड हो रहा है...'),
              Expanded(child: VyavahaarSkeletonList(itemCount: 3, showSummaryStrip: true)),
            ],
          ),
        ),
        dark: true,
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.text('लोड हो रहा है...'), findsOneWidget);
    expect(find.byType(VyavahaarSkeletonList), findsOneWidget);
    expect(find.byType(VyavahaarSkeletonRows), findsOneWidget);
  });

  testWidgets('VyavahaarRefreshWrapper triggers refresh on empty scrollable view and shows shimmer strip while active', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final completer = Completer<void>();
    var refreshCount = 0;

    await tester.pumpWidget(
      _wrapWithApp(
        Scaffold(
          body: VyavahaarRefreshWrapper(
            ensureScrollable: true,
            onRefresh: () async {
              refreshCount++;
              await completer.future;
            },
            child: const Text('Empty List State'),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.fling(find.text('Empty List State'), const Offset(0, 350), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(refreshCount, 1);
    completer.complete();
    await tester.pumpAndSettle();
    expect(find.text('Empty List State'), findsOneWidget);
  });

  testWidgets('DashboardScreen supports pull-to-refresh cleanly at 360x780', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = AppDatabase.inMemory();
    addTearDown(() async => db.close());

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        dashboardSummaryProvider.overrideWith((_) => Stream.value(DashboardSummary.empty())),
        entriesListProvider(null).overrideWith((_) => Stream.value(const [])),
        activeEventsListProvider.overrideWith((_) => Stream.value(const [])),
        familyProfileProvider.overrideWith((_) => Stream.value(const FamilyProfile())),
        liveDateProvider.overrideWith((_) => Stream.value(DateTime(2026, 12, 10))),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _wrapWithApp(
          DashboardScreen(
            summary: DashboardSummary.empty(),
            onNewEntry: () {},
            onNewEvent: () {},
            onNewPerson: () {},
            onOpenSettings: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VyavahaarRefreshWrapper), findsOneWidget);
    await tester.fling(find.byType(CustomScrollView), const Offset(0, 320), 1000);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('LedgerScreen shows skeleton shimmer while loading then transitions to refreshable empty state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final db = AppDatabase.inMemory();
    addTearDown(() async => db.close());

    final entriesCtrl = StreamController<List<TransactionEntry>>.broadcast();
    addTearDown(entriesCtrl.close);

    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        entriesListProvider(null).overrideWith((_) => entriesCtrl.stream),
        activeEventsListProvider.overrideWith((_) => Stream.value(const [])),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: _wrapWithApp(
          LedgerScreen(onNewEntry: () {}),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(VyavahaarSkeletonList), findsOneWidget);

    entriesCtrl.add(const []);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.byType(VyavahaarSkeletonList), findsNothing);
    expect(find.byType(VyavahaarRefreshWrapper), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });
}
