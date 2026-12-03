import 'dart:ffi' hide Size;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/features/legal/presentation/legal_and_support_screens.dart';
import 'package:vyavahaar/src/features/legal/presentation/legal_content.dart';
import 'package:vyavahaar/src/features/settings/services/backup_service.dart';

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

  test('AndroidManifest complies with Google Play Store permission & backup rules', () {
    final manifestFile = File('android/app/src/main/AndroidManifest.xml');
    expect(manifestFile.existsSync(), isTrue);
    final manifest = manifestFile.readAsStringSync();

    // Must never declare restricted or unnecessary permissions
    expect(manifest.contains('MANAGE_EXTERNAL_STORAGE'), isFalse);
    expect(manifest.contains('CALL_PHONE'), isFalse);
    expect(manifest.contains('WRITE_CONTACTS'), isFalse);
    expect(manifest.contains('ACCESS_FINE_LOCATION'), isFalse);
    expect(manifest.contains('RECORD_AUDIO'), isFalse);

    // Must disable unencrypted cloud auto-backup & keep least-privilege flags
    expect(manifest.contains('android:allowBackup="false"'), isTrue);
    expect(manifest.contains('neverForLocation'), isTrue);
  });

  test('BackupService.eraseAllLocalData wipes all user rows and preserves schema', () async {
    final db = AppDatabase.inMemory();
    addTearDown(db.close);

    final tempDir = await Directory.systemTemp.createTemp('vya_erase_test_');
    addTearDown(() async {
      if (tempDir.existsSync()) await tempDir.delete(recursive: true);
    });

    await db.customStatement(
      "INSERT INTO people (id, full_name, created_at, updated_at) "
      "VALUES ('p1', 'Ramesh Mama', '2026-12-01T10:00:00Z', '2026-12-01T10:00:00Z');",
    );
    await db.customStatement(
      "INSERT INTO events (id, title, event_type, event_date, created_at, updated_at) "
      "VALUES ('e1', 'Sister Wedding', 'Wedding', '2026-12-20', '2026-12-01T10:00:00Z', '2026-12-01T10:00:00Z');",
    );

    final service = BackupService(db);
    var stats = await service.getStorageOverview(overrideBaseDir: tempDir);
    expect(stats.peopleCount, 1);
    expect(stats.eventsCount, 1);

    await service.eraseAllLocalData(overrideBaseDir: tempDir);

    stats = await service.getStorageOverview(overrideBaseDir: tempDir);
    expect(stats.peopleCount, 0);
    expect(stats.eventsCount, 0);
    expect(stats.entriesCount, 0);
  });

  testWidgets('LegalHubScreen, LegalDocumentScreen, and HelpSupportScreen render cleanly at 360x780', (tester) async {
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

    Widget wrap(Widget child) {
      return UncontrolledProviderScope(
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
          home: child,
        ),
      );
    }

    await tester.pumpWidget(wrap(const LegalHubScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Privacy Policy'), findsOneWidget);
    expect(find.text('Terms & Conditions'), findsOneWidget);
    expect(find.text('Permissions & Data Safety'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(wrap(const LegalDocumentScreen(kind: LegalDocKind.permissions)));
    await tester.pumpAndSettle();
    expect(find.text('CAMERA'), findsOneWidget);
    expect(find.text('READ_CONTACTS'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(wrap(const HelpSupportScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Email Developer'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Erase All Local Data'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Erase All Local Data'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
    await db.close();
  });
}
