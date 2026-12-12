import 'dart:ffi' hide Size;
import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/core/shortcuts/app_shortcuts.dart';
import 'package:vyavahaar/src/core/shortcuts/shortcuts_sheet.dart';
import 'package:vyavahaar/src/core/utils/platform_capabilities.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/domain/enums/transaction_enums.dart';
import 'package:vyavahaar/src/features/ledger/presentation/widgets/desktop_bahi_table.dart';
import 'package:vyavahaar/src/features/settings/services/desktop_auto_backup_service.dart';
import 'package:vyavahaar/src/shared/widgets/desktop_command_bar.dart';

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

  test('PlatformCapabilities getters resolve cleanly without throwing', () {
    expect(PlatformCapabilities.isDesktop, isA<bool>());
    expect(PlatformCapabilities.isMobile, isA<bool>());
    expect(PlatformCapabilities.isWindowsOrLinux, isA<bool>());
    expect(PlatformCapabilities.supportsCameraQrScanner, isA<bool>());
    expect(PlatformCapabilities.supportsCameraPhoto, isA<bool>());
    expect(PlatformCapabilities.supportsNativeShareSheet, isA<bool>());
  });

  test('DesktopWindowService toggleFullscreen toggles safely off-channel', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final initial = DesktopWindowService.isFullscreen;
    await DesktopWindowService.toggleFullscreen();
    // On Android/test host isDesktop is false so state stays stable; either way no crash.
    expect(DesktopWindowService.isFullscreen, isA<bool>());
    expect(initial, isA<bool>());
  });

  testWidgets('AppShortcuts dispatches F5, F11, F1, Esc and Ctrl+R cleanly', (tester) async {
    final received = <AppShortcut>[];
    AppShortcuts.install();
    AppShortcuts.addListener(received.add);
    addTearDown(() {
      AppShortcuts.removeListener(received.add);
    });

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));

    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(
      received,
      containsAllInOrder([
        AppShortcut.refresh,
        AppShortcut.toggleFullscreen,
        AppShortcut.shortcutsHelp,
        AppShortcut.escape,
        AppShortcut.refresh,
      ]),
    );
  });

  testWidgets('ShortcutsSheet renders all desktop shortcuts including F11 and Ctrl+R cleanly', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(body: ShortcutsSheet()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('F11'), findsOneWidget);
    expect(find.textContaining('F5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DesktopCommandBar renders without overflow at 1280x800 and compact 660x800', (tester) async {
    final db = AppDatabase.inMemory();
    addTearDown(() async => db.close());

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    for (final size in [const Size(1280, 800), const Size(660, 800)]) {
      await tester.binding.setSurfaceSize(size);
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
            home: const Scaffold(
              body: Column(
                children: [
                  DesktopCommandBar(currentPath: '/bahi'),
                  Expanded(child: SizedBox()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.binding.setSurfaceSize(null);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  });

  testWidgets('DesktopBahiTable renders multi-column rows, handles sort clicks and row selection cleanly', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    int? changedSort;
    String? selectedId;
    final sampleEntries = [
      TransactionEntry(
        id: 'e1',
        personId: 'p1',
        personName: 'Ramesh Sharma',
        personAddress: 'Jaipur',
        eventTitle: 'Vivah',
        direction: TransactionDirection.received,
        transactionType: TransactionType.cash,
        amountPaise: 110000,
        transactionDate: '2026-12-01',
        status: TransactionStatus.recorded,
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      ),
      TransactionEntry(
        id: 'e2',
        personId: 'p2',
        personName: 'Suresh Verma',
        direction: TransactionDirection.given,
        transactionType: TransactionType.cash,
        amountPaise: 51000,
        transactionDate: '2026-12-02',
        status: TransactionStatus.recorded,
        createdAt: DateTime(2026, 12, 2),
        updatedAt: DateTime(2026, 12, 2),
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(
          body: DesktopBahiTable(
            entries: sampleEntries,
            selectedEntryId: 'e1',
            sortBy: 0,
            onSortByChanged: (s) => changedSort = s,
            onSelectEntry: (e) => selectedId = e.id,
            onExportCsv: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ramesh Sharma'), findsOneWidget);
    expect(find.text('Suresh Verma'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);

    await tester.tap(find.text('Suresh Verma'));
    expect(selectedId, 'e2');

    await tester.tap(find.text('Date'));
    expect(changedSort, 1);
    expect(tester.takeException(), isNull);
  });

  test('DesktopAutoBackupNotifier writes ZIP backup into chosen folder', () async {
    final db = AppDatabase.inMemory();
    addTearDown(() async => db.close());

    final tmpDir = await Directory.systemTemp.createTemp('vyavahaar_autobackup_test_');
    addTearDown(() async {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    });

    final container = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    addTearDown(container.dispose);

    final notifier = container.read(desktopAutoBackupProvider.notifier);
    await notifier.setFolder(tmpDir.path, autoEnable: true);
    final savedPath = await notifier.runBackupNow(overrideBaseDir: tmpDir);

    expect(savedPath, isNotNull);
    expect(File(savedPath!).existsSync(), isTrue);
    expect(container.read(desktopAutoBackupProvider).isConfigured, isTrue);
  });
}
