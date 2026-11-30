import 'dart:convert';
import 'dart:ffi' hide Size;
import 'dart:io';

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
import 'package:vyavahaar/src/features/sync/data/sync_repository.dart';
import 'package:vyavahaar/src/features/sync/presentation/live_sync_screen.dart';
import 'package:vyavahaar/src/features/sync/services/local_sync_notifier.dart';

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

class _RealHttpOverrides extends HttpOverrides {}

void main() {
  _configureLinuxSqlite();
  drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('SyncPairingInfo', () {
    test('parses QR JSON payload and Browser URL', () {
      const info = SyncPairingInfo(
        ip: '192.168.43.1',
        port: 8765,
        pin: '4829',
        name: 'Host Phone',
      );

      final parsedJson = SyncPairingInfo.tryParse(info.toQrPayload());
      expect(parsedJson, isNotNull);
      expect(parsedJson!.ip, '192.168.43.1');
      expect(parsedJson.port, 8765);
      expect(parsedJson.pin, '4829');
      expect(parsedJson.name, 'Host Phone');

      final parsedUrl = SyncPairingInfo.tryParse(info.browserUrl);
      expect(parsedUrl, isNotNull);
      expect(parsedUrl!.ip, '192.168.43.1');
      expect(parsedUrl.port, 8765);
      expect(parsedUrl.pin, '4829');

      expect(SyncPairingInfo.tryParse('not valid json'), isNull);
      expect(SyncPairingInfo.tryParse('http://192.168.1.5:8765/'), isNull);
    });
  });

  group('SyncRepository LWW merge & Browser Desk', () {
    late AppDatabase dbA;
    late AppDatabase dbB;
    late SyncRepository repoA;
    late SyncRepository repoB;

    setUp(() {
      dbA = AppDatabase.inMemory();
      dbB = AppDatabase.inMemory();
      repoA = SyncRepository(dbA);
      repoB = SyncRepository(dbB);
    });

    tearDown(() async {
      await dbA.close();
      await dbB.close();
    });

    test('exports from DB A, merges to DB B, and honors newer updated_at', () async {
      await dbA.into(dbA.people).insert(
            PeopleCompanion.insert(
              id: 'p1',
              fullName: 'Ramesh Sharma',
              address: const drift.Value('Rampur'),
              createdAt: const drift.Value('2026-11-30T08:00:00.000'),
              updatedAt: const drift.Value('2026-11-30T08:00:00.000'),
            ),
          );
      await dbA.into(dbA.entries).insert(
            EntriesCompanion.insert(
              id: 'e1',
              personId: 'p1',
              direction: 'received',
              transactionType: const drift.Value('cash'),
              status: const drift.Value('recorded'),
              amountPaise: drift.Value(BigInt.from(51000)),
              transactionDate: '2026-11-30',
              createdAt: const drift.Value('2026-11-30T08:01:00.000'),
              updatedAt: const drift.Value('2026-11-30T08:01:00.000'),
            ),
          );

      final payload = await repoA.exportPayload(sourceDeviceId: 'device-a');
      final applied = await repoB.mergePayload(payload);
      expect(applied, greaterThanOrEqualTo(2));

      final syncedPeople = await dbB.select(dbB.people).get();
      final syncedEntries = await dbB.select(dbB.entries).get();
      expect(syncedPeople.map((p) => p.fullName), contains('Ramesh Sharma'));
      expect(syncedEntries.single.amountPaise, BigInt.from(51000));

      // Older update from A must NOT overwrite newer edit on B
      await dbB.customStatement(
        "UPDATE entries SET amount_paise = 110000, updated_at = '2026-11-30T09:00:00.000' WHERE id = 'e1'",
      );
      final stalePayload = await repoA.exportPayload(sourceDeviceId: 'device-a');
      await repoB.mergePayload(stalePayload);
      final afterStale = await dbB.select(dbB.entries).get();
      expect(afterStale.single.amountPaise, BigInt.from(110000));
    });

    test('createBrowserDeskEntry inserts matching person + cash entry and builds feed', () async {
      await repoA.createBrowserDeskEntry(
        personName: 'Suresh Verma',
        village: 'Sonpur',
        direction: 'received',
        amountRupees: 1100,
        notes: 'Desk 1',
      );
      // Second entry for same person reuses existing person row
      await repoA.createBrowserDeskEntry(
        personName: 'Suresh Verma',
        village: 'Sonpur',
        direction: 'given',
        amountRupees: 501,
      );

      final people = await dbA.select(dbA.people).get();
      final entries = await dbA.select(dbA.entries).get();
      expect(people.length, 1);
      expect(entries.length, 2);

      final feed = await repoA.buildBrowserDeskFeed();
      final recent = feed['recentEntries'] as List;
      expect(recent.length, 2);
      expect(recent.first['person_name'], 'Suresh Verma');
    });
  });

  group('LocalSyncNotifier end-to-end LAN/WebSocket & Browser HTTP', () {
    test('Host and Client sync bidirectionally over 127.0.0.1 and serve Browser Desk API', () async {
      final hostDb = AppDatabase.inMemory();
      final clientDb = AppDatabase.inMemory();

      final hostContainer = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(hostDb)],
      );
      final clientContainer = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(clientDb)],
      );

      try {
        final hostNotifier = hostContainer.read(localSyncProvider.notifier);
        final clientNotifier = clientContainer.read(localSyncProvider.notifier);

        // Seed host before starting
        await hostDb.into(hostDb.people).insert(
              PeopleCompanion.insert(
                id: 'host-p1',
                fullName: 'Mahesh Ji',
                createdAt: const drift.Value('2026-11-30T08:10:00.000'),
                updatedAt: const drift.Value('2026-11-30T08:10:00.000'),
              ),
            );

        await hostNotifier.startHost(preferredPort: 0, bindIp: '127.0.0.1');
        final hostState = hostContainer.read(localSyncProvider);
        expect(hostState.role, SyncRole.host);
        expect(hostState.pairingInfo, isNotNull);

        final pairing = hostState.pairingInfo!;
        final joined = await clientNotifier.joinHost(
          pairing,
          customName: 'Phone B',
        );
        expect(joined, isTrue);

        // Wait briefly for initial full snapshot to reach client
        await Future<void>.delayed(const Duration(milliseconds: 250));
        final clientPeople = await clientDb.select(clientDb.people).get();
        expect(clientPeople.map((p) => p.fullName), contains('Mahesh Ji'));
        expect(
          hostContainer.read(localSyncProvider).peers.map((p) => p.name),
          contains('Phone B'),
        );

        // Add record on Client -> push to Host
        await clientDb.into(clientDb.people).insert(
              PeopleCompanion.insert(
                id: 'client-p2',
                fullName: 'Anita Devi',
                createdAt: const drift.Value('2026-11-30T08:20:00.000'),
                updatedAt: const drift.Value('2026-11-30T08:20:00.000'),
              ),
            );
        await clientNotifier.pushDeltaNow(fullSnapshot: true);
        await Future<void>.delayed(const Duration(milliseconds: 250));

        final hostPeopleAfter = await hostDb.select(hostDb.people).get();
        expect(hostPeopleAfter.map((p) => p.fullName), contains('Anita Devi'));

        // Computer Browser Desk HTTP GET / and POST /api/entry
        await HttpOverrides.runWithHttpOverrides(() async {
          final httpClient = HttpClient();
          try {
            final req = await httpClient.getUrl(
              Uri.parse('http://127.0.0.1:${pairing.port}/?pin=${pairing.pin}'),
            );
            final res = await req.close();
            expect(res.statusCode, 200);
            final htmlBody = await utf8.decodeStream(res);
            expect(htmlBody, contains('Vyavahaar • Live Counter'));

            final postReq = await httpClient.postUrl(
              Uri.parse(
                'http://127.0.0.1:${pairing.port}/api/entry?pin=${pairing.pin}',
              ),
            );
            postReq.headers.contentType = ContentType.json;
            postReq.write(jsonEncode({
              'personName': 'PC Counter Guest',
              'village': 'Bikaner',
              'direction': 'received',
              'amountRupees': 2100,
            }));
            final postRes = await postReq.close();
            expect(postRes.statusCode, 200);

            await Future<void>.delayed(const Duration(milliseconds: 250));
            final hostAfterPc = await hostDb.select(hostDb.people).get();
            expect(
              hostAfterPc.map((p) => p.fullName),
              contains('PC Counter Guest'),
            );
          } finally {
            httpClient.close(force: true);
          }
        }, _RealHttpOverrides());

        await clientNotifier.stopSync();
        await hostNotifier.stopSync();
      } finally {
        hostContainer.dispose();
        clientContainer.dispose();
        await hostDb.close();
        await clientDb.close();
      }
    });
  });

  group('LiveSyncScreen widget', () {
    testWidgets('renders idle controls at 360x780 without overflow', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            locale: const Locale('hi'),
            supportedLocales: const [
              Locale('en'),
              Locale('hi'),
              Locale('ur'),
            ],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const LiveSyncScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LiveSyncScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
