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
import 'package:vyavahaar/src/core/services/native_platform_service.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/features/reminders/data/live_notification_notifier.dart';
import 'package:vyavahaar/src/features/reminders/presentation/reminders_screen.dart';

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

  group('NativePlatformService routing & reminder scheduling helpers', () {
    test('parses deep-link routes and quick isolated routes accurately', () {
      final remTarget =
          NativePlatformService.parseRoutePayload('/reminders?id=rem_42');
      expect(remTarget, isNotNull);
      expect(remTarget!.route, '/reminders?id=rem_42');
      expect(remTarget.isQuickIsolated, isFalse);

      final eventTarget =
          NativePlatformService.parseRoutePayload('/event/ev_101');
      expect(eventTarget, isNotNull);
      expect(eventTarget!.route, '/event/ev_101');
      expect(eventTarget.isQuickIsolated, isFalse);

      final quickTarget =
          NativePlatformService.parseRoutePayload('__quick__:/counter?eventId=ev_1');
      expect(quickTarget, isNotNull);
      expect(quickTarget!.route, '/counter?eventId=ev_1');
      expect(quickTarget.isQuickIsolated, isTrue);
    });

    test('parseReminderTriggerTime combines YYYY-MM-DD and HH:mm with 09:00 fallback', () {
      final custom = NativePlatformService.parseReminderTriggerTime(
        '2026-12-15',
        '14:35',
      );
      expect(custom, equals(DateTime(2026, 12, 15, 14, 35)));

      final fallback = NativePlatformService.parseReminderTriggerTime(
        '2026-12-15',
        null,
      );
      expect(fallback, equals(DateTime(2026, 12, 15, 9, 0)));
    });

    test('event and reminder notification IDs stay in disjoint ranges', () {
      final evId = NativePlatformService.eventNotificationId('same_id');
      final remId = NativePlatformService.reminderNotificationId('same_id');
      expect(evId, inInclusiveRange(1000, 50999));
      expect(remId, inInclusiveRange(52000, 101999));
      expect(evId, isNot(equals(remId)));
    });
  });

  group('RemindersDao CRUD & NotificationPreferencesNotifier times', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.inMemory();
    });

    tearDown(() async {
      await db.close();
    });

    test('inserts, updates with linked entry, completes, and stores custom time', () async {
      await db.into(db.people).insert(
            PeopleCompanion.insert(id: 'p1', fullName: 'Ramu Ji'),
          );
      await db.into(db.entries).insert(
            EntriesCompanion.insert(
              id: 'ent_1',
              personId: 'p1',
              direction: 'received',
              amountPaise: drift.Value(BigInt.from(50100)),
              transactionDate: '2026-11-30',
            ),
          );

      await db.remindersDao.insertReminder(
        RemindersCompanion.insert(
          id: 'r1',
          reminderDate: '2026-12-01',
          title: 'Initial Title',
        ),
      );
      await db.remindersDao.updateReminder(
        id: 'r1',
        title: 'Updated Title',
        reminderDate: '2026-12-05',
        notes: 'Bring slip',
        entryId: 'ent_1',
      );

      final updated = await db.remindersDao.getReminderById('r1');
      expect(updated, isNotNull);
      expect(updated!.title, 'Updated Title');
      expect(updated.reminderDate, '2026-12-05');
      expect(updated.notes, 'Bring slip');
      expect(updated.entryId, 'ent_1');

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      final notifier = container.read(notificationPrefsProvider.notifier);
      await notifier.setReminderTime('r1', '16:45');
      expect(notifier.timeForReminder('r1'), '16:45');

      await notifier.removeReminderTime('r1');
      expect(notifier.timeForReminder('r1'), '09:00');
    });
  });

  group('RemindersScreen deep-link & tap-to-view widget tests', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.inMemory();
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('opens exact Reminder Detail Sheet when launched via initialReminderId and shows linked entry', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.runAsync(() async {
        await db.into(db.people).insert(
              PeopleCompanion.insert(id: 'p_deep', fullName: 'Kishan Lal'),
            );
        await db.into(db.entries).insert(
              EntriesCompanion.insert(
                id: 'ent_deep',
                personId: 'p_deep',
                direction: 'received',
                amountPaise: drift.Value(BigInt.from(110000)),
                transactionDate: '2026-11-30',
              ),
            );
        await db.remindersDao.insertReminder(
          RemindersCompanion.insert(
            id: 'rem_deep',
            entryId: const drift.Value('ent_deep'),
            reminderDate: '2026-12-20',
            title: 'Call Kishan Lal for Shagun',
            notes: const drift.Value('Evening counter check'),
          ),
        );
      });

      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          activeEventsListProvider.overrideWith((_) => Stream.value(const [])),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(notificationPrefsProvider.notifier)
          .setReminderTime('rem_deep', '18:30');

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('hi'),
            supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const RemindersScreen(initialReminderId: 'rem_deep'),
          ),
        ),
      );

      // Let stream + post-frame linked entry lookup settle
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pumpAndSettle();

      expect(find.text('Call Kishan Lal for Shagun'), findsWidgets);
      expect(find.text('Evening counter check'), findsWidgets);
      expect(find.text('6:30 PM'), findsWidgets);
      expect(find.textContaining('Kishan Lal'), findsWidgets);
      expect(tester.takeException(), isNull);

      // Unmount widget & pump past Drift's 0ms StreamQueryStore.markAsClosed timer
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });
  });
}
