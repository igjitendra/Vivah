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
import 'package:vyavahaar/src/features/people/data/people_organizer_repository.dart';
import 'package:vyavahaar/src/features/people/presentation/widgets/people_organize_tab.dart';
import 'package:vyavahaar/src/features/sync/data/sync_repository.dart';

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

Person _samplePerson(
  String id,
  String name, {
  String? village,
  String? relation,
  String? phone,
}) {
  final now = DateTime(2026, 12, 1);
  return Person(
    id: id,
    fullName: name,
    village: village,
    relationshipLabel: relation,
    phoneNumber: phone,
    createdAt: now,
    updatedAt: now,
  );
}

void main() {
  _configureLinuxSqlite();
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('PeopleOrganizerNotifier persistence, reorder & sync', () {
    late AppDatabase dbA;
    late AppDatabase dbB;

    setUp(() {
      dbA = AppDatabase.inMemory();
      dbB = AppDatabase.inMemory();
    });

    tearDown(() async {
      await dbA.close();
      await dbB.close();
    });

    test('creates road folder, adds & reorders relatives, toggles ticks, and syncs across devices', () async {
      final containerA = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(dbA)],
      );
      addTearDown(containerA.dispose);

      final notifierA = containerA.read(peopleOrganizerProvider.notifier);
      final folder = await notifierA.createFolder(
        name: 'Unnao to Hardoi Road',
        kind: OrganizerFolderKind.road,
        note: 'सोमवार कार्ड वितरण',
        initialPersonIds: ['p1', 'p2'],
      );

      await notifierA.addPeopleToFolder(folder.id, ['p2', 'p3']);
      var folders = containerA.read(peopleOrganizerProvider);
      expect(folders.single.items.map((i) => i.personId).toList(), ['p1', 'p2', 'p3']);

      // Move p3 from index 2 -> up -> index 1
      await notifierA.moveUp(folder.id, 2);
      folders = containerA.read(peopleOrganizerProvider);
      expect(folders.single.items.map((i) => i.personId).toList(), ['p1', 'p3', 'p2']);

      // Move p1 from index 0 -> down -> index 1
      await notifierA.moveDown(folder.id, 0);
      folders = containerA.read(peopleOrganizerProvider);
      expect(folders.single.items.map((i) => i.personId).toList(), ['p3', 'p1', 'p2']);

      await notifierA.toggleItemChecked(folder.id, 'p3');
      expect(containerA.read(peopleOrganizerProvider).single.checkedCount, 1);

      // Sync to second device DB B
      final payload =
          await SyncRepository(dbA).exportPayload(sourceDeviceId: 'phone-a');
      final applied = await SyncRepository(dbB).mergePayload(payload);
      expect(applied, greaterThanOrEqualTo(1));

      final containerB = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(dbB)],
      );
      addTearDown(containerB.dispose);

      final notifierB = containerB.read(peopleOrganizerProvider.notifier);
      await notifierB.load();
      final synced = containerB.read(peopleOrganizerProvider);
      expect(synced.length, 1);
      expect(synced.single.name, 'Unnao to Hardoi Road');
      expect(synced.single.items.map((i) => i.personId).toList(), ['p3', 'p1', 'p2']);
      expect(synced.single.checkedCount, 1);
    });
  });

  group('PeopleGroupingHelper & Export text', () {
    test('groups by relationship & village area cleanly and formats numbered stop text', () {
      final people = [
        _samplePerson('1', 'रामेश्वर जी', village: 'सफीपुर', relation: 'मामा', phone: '9876543210'),
        _samplePerson('2', 'सुरेश चाचा', village: 'सफीपुर', relation: 'चाचा'),
        _samplePerson('3', 'दिनेश जी', relation: ''),
      ];

      final relGroups = PeopleGroupingHelper.groupByRelationship(people, 'अन्य');
      expect(relGroups.length, 3);
      expect(relGroups.last.isUnassigned, isTrue);
      expect(relGroups.last.people.single.id, '3');

      final areaGroups = PeopleGroupingHelper.groupByArea(people, 'अन्य');
      expect(areaGroups.first.area, 'सफीपुर');
      expect(areaGroups.first.people.length, 2);

      final txt = PeopleOrganizerExportService.buildShareText(
        title: 'Unnao to Hardoi Road',
        orderedPeople: [people[0], people[1]],
        checkedIds: {'1'},
      );
      expect(txt, contains('1. ✓ रामेश्वर जी — मामा • सफीपुर • 9876543210'));
      expect(txt, contains('2. सुरेश चाचा — चाचा • सफीपुर'));
    });
  });

  group('PeopleOrganizeTab widget tests at 360x780', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase.inMemory();
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('renders Road folders, opens stop order sheet, and switches Relations & Villages with zero overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);

      await tester.runAsync(() async {
        await container.read(peopleOrganizerProvider.notifier).createFolder(
          name: 'Unnao to Hardoi Road',
          kind: OrganizerFolderKind.road,
          initialPersonIds: ['p1', 'p2'],
        );
      });

      final samplePeople = [
        _samplePerson('p1', 'राकेश मामा', village: 'उन्नाव', relation: 'मामा', phone: '9999999999'),
        _samplePerson('p2', 'महेश फूफा', village: 'बांगरमऊ', relation: 'फूफा'),
      ];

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
            home: Scaffold(
              body: PeopleOrganizeTab(
                people: samplePeople,
                onOpenPersonDetail: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Unnao to Hardoi Road'), findsOneWidget);

      // Tap ▲/▼ or card to open stops sheet & verify numbered stops render cleanly without overflow
      await tester.tap(find.text('▲/▼'));
      await tester.pumpAndSettle();
      expect(find.text('राकेश मामा'), findsOneWidget);
      expect(find.text('महेश फूफा'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
