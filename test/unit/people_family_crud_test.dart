import 'dart:ffi';

import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/data/repositories/families_repository.dart';
import 'package:vyavahaar/src/data/repositories/people_repository.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/shared/widgets/profile_share_actions.dart';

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

  group('Relative Delete & Family Edit/Archive Data Integrity Tests', () {
    test(
      'deletePersonSafely hard-deletes unused person and gracefully archives person with archived or active entries without FK crash',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(() async => db.close());
        final peopleRepo = DriftPeopleRepository(db);
        final now = DateTime.utc(2026, 11, 29);

        final pUnused = Person(
          id: 'p-unused',
          fullName: 'Ramesh Unused',
          phoneNumber: '9876543210',
          secondaryPhones: const ['9123456789'],
          emails: const ['ramesh@example.com'],
          createdAt: now,
          updatedAt: now,
        );
        final pArchivedTx = Person(
          id: 'p-archived-tx',
          fullName: 'Ankit Archived Entry',
          createdAt: now,
          updatedAt: now,
        );
        final pActiveTx = Person(
          id: 'p-active-tx',
          fullName: 'Atul Active Entry',
          createdAt: now,
          updatedAt: now,
        );

        await peopleRepo.createPerson(pUnused);
        await peopleRepo.createPerson(pArchivedTx);
        await peopleRepo.createPerson(pActiveTx);

        // Link pUnused as host on an event to verify host_person_id clearing
        await db.into(db.events).insert(
              EventsCompanion.insert(
                id: 'ev-host-1',
                title: 'Sample Vivah',
                eventType: 'marriage',
                eventDate: '2026-12-01',
              ),
            );
        await db.customUpdate(
          'UPDATE events SET host_person_id = ? WHERE id = ?',
          variables: [
            drift.Variable.withString('p-unused'),
            drift.Variable.withString('ev-host-1'),
          ],
          updates: {db.events},
        );

        // Insert an already-archived transaction for pArchivedTx (previously caused FK crash!)
        await db.into(db.entries).insert(
              EntriesCompanion.insert(
                id: 'e-arch-1',
                personId: 'p-archived-tx',
                direction: 'received',
                amountPaise: drift.Value(BigInt.from(110000)),
                transactionDate: '2026-11-20',
                archivedAt: const drift.Value('2026-11-21T10:00:00Z'),
              ),
            );

        // Insert an active transaction for pActiveTx
        await db.into(db.entries).insert(
              EntriesCompanion.insert(
                id: 'e-act-1',
                personId: 'p-active-tx',
                direction: 'given',
                amountPaise: drift.Value(BigInt.from(51000)),
                transactionDate: '2026-11-22',
              ),
            );

        // 1. Unused person -> hard deleted cleanly
        expect(await peopleRepo.canDeletePerson('p-unused'), isTrue);
        final hardDeletedUnused = await peopleRepo.deletePersonSafely('p-unused');
        expect(hardDeletedUnused, isTrue);
        expect(await peopleRepo.getPersonById('p-unused'), isNull);

        // Host link on event should be cleared cleanly
        final hostRows = await db.customSelect(
          'SELECT host_person_id FROM events WHERE id = ?',
          variables: [drift.Variable.withString('ev-host-1')],
        ).get();
        expect(hostRows.first.data['host_person_id'], isNull);

        // 2. Person with archived entry -> NO FK crash, hidden from active directory!
        expect(await peopleRepo.canDeletePerson('p-archived-tx'), isTrue);
        final hardDeletedArchivedTx = await peopleRepo.deletePersonSafely('p-archived-tx');
        expect(hardDeletedArchivedTx, isFalse);

        final activeAfter2 = await peopleRepo.getAllActivePeople();
        expect(activeAfter2.any((p) => p.id == 'p-archived-tx'), isFalse);

        // 3. Bulk delete removes remaining pActiveTx cleanly via archival
        final bulkRes = await peopleRepo.bulkDeleteSafely(['p-active-tx']);
        expect(bulkRes.archived, equals(1));
        expect(await peopleRepo.getAllActivePeople(), isEmpty);
      },
    );

    test(
      'FamiliesRepository.updateFamily edits name/description/notes in place and archiveFamily unlinks members',
      () async {
        final db = AppDatabase.inMemory();
        addTearDown(() async => db.close());
        final familiesRepo = DriftFamiliesRepository(db);
        final peopleRepo = DriftPeopleRepository(db);
        final now = DateTime.utc(2026, 11, 29);

        final fam = Family(
          id: 'fam-1',
          name: 'Bauva Mama - katiyana',
          description: 'katiyaana',
          createdAt: now,
          updatedAt: now,
        );
        await familiesRepo.createFamily(fam);

        await peopleRepo.createPerson(
          Person(
            id: 'p-fam-member',
            familyId: 'fam-1',
            fullName: 'Atul Katiyan',
            createdAt: now,
            updatedAt: now,
          ),
        );

        // Edit spelling and add notes
        await familiesRepo.updateFamily(
          Family(
            id: 'fam-1',
            name: 'Bauva Mama - Katiyana',
            description: 'Katiyana, Unnao',
            notes: 'Nanihal family',
            createdAt: now,
            updatedAt: DateTime.utc(2026, 11, 29, 10),
          ),
        );

        final updated = await familiesRepo.getFamilyById('fam-1');
        expect(updated, isNotNull);
        expect(updated!.name, equals('Bauva Mama - Katiyana'));
        expect(updated.description, equals('Katiyana, Unnao'));
        expect(updated.notes, equals('Nanihal family'));

        // Archive family -> disappears from active families AND unlinks member without deleting member
        await familiesRepo.archiveFamily('fam-1');
        expect(await familiesRepo.getAllActiveFamilies(), isEmpty);
        final memberAfter = await peopleRepo.getPersonById('p-fam-member');
        expect(memberAfter, isNotNull);
        expect(memberAfter!.familyId, isNull);
      },
    );
  });

  group('Root Navigator Bottom Sheet Layering Above Footer Bar', () {
    testWidgets(
      'showRelativeShareSheet renders on root Navigator above ShellRoute footer overlay',
      (tester) async {
        final rootNavKey = GlobalKey<NavigatorState>();
        final shellNavKey = GlobalKey<NavigatorState>();
        final now = DateTime.utc(2026, 11, 29);
        final testPerson = Person(
          id: 'p-ui-1',
          fullName: 'Atul Katiyan',
          relationshipLabel: 'रिश्तेदार',
          createdAt: now,
          updatedAt: now,
        );

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              navigatorKey: rootNavKey,
              locale: const Locale('en'),
              theme: AppTheme.lightTheme,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: const [Locale('en'), Locale('hi')],
              home: Stack(
                children: [
                  Navigator(
                    key: shellNavKey,
                    onGenerateRoute: (_) => MaterialPageRoute<void>(
                      builder: (nestedCtx) => Scaffold(
                        body: Center(
                          child: ElevatedButton(
                            onPressed: () => ProfileShareActions.showRelativeShareSheet(
                              nestedCtx,
                              testPerson,
                            ),
                            child: const Text('Open Share'),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Simulated footer pill sitting above nested shell Navigator
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 12,
                    child: GestureDetector(
                      onTap: () {},
                      child: Container(
                        height: 60,
                        color: Colors.white,
                        child: const Center(child: Text('Footer Tab Bar')),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        await tester.tap(find.text('Open Share'));
        await tester.pumpAndSettle();

        // Sheet should be on root Navigator (hit-testable above Footer Tab Bar!)
        final exportFinder = find.text('Export as vCard (.vcf)');
        expect(exportFinder, findsOneWidget);
        expect(exportFinder.hitTestable(), findsOneWidget);
      },
    );
  });
}
