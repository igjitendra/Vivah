import 'dart:ffi' hide Size;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/router/app_router.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/core/services/native_platform_service.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';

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

  group('NativePlatformService.parseRoutePayload', () {
    test('returns null for null or empty payloads', () {
      expect(NativePlatformService.parseRoutePayload(null), isNull);
      expect(NativePlatformService.parseRoutePayload(''), isNull);
      expect(NativePlatformService.parseRoutePayload('__quick__:'), isNull);
    });

    test('parses quick isolated shortcut and widget routes cleanly', () {
      final mila = NativePlatformService.parseRoutePayload(
        '__quick__:/entry/new?direction=received',
      );
      expect(mila, isNotNull);
      expect(mila!.route, '/entry/new?direction=received');
      expect(mila.isQuickIsolated, isTrue);

      final qr = NativePlatformService.parseRoutePayload(
        '__quick__:/scan-event',
      );
      expect(qr, isNotNull);
      expect(qr!.route, '/scan-event');
      expect(qr.isQuickIsolated, isTrue);
    });

    test('parses normal notification routes as non-isolated', () {
      final target = NativePlatformService.parseRoutePayload('/reminders');
      expect(target, isNotNull);
      expect(target!.route, '/reminders');
      expect(target.isQuickIsolated, isFalse);
    });
  });

  group('resolveVyavahaarDeepLinkUri (Android Shortcuts & Widgets)', () {
    test('resolves all Android Launcher App Shortcut vyavahaar://quick/* URIs', () {
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/mila')),
        '/entry/new?direction=received',
      );
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/diya')),
        '/entry/new?direction=given',
      );
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/scan')),
        '/scan-event',
      );
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/nauta')),
        '/nauta',
      );
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/counter')),
        '/counter',
      );
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/reminders')),
        '/reminders',
      );
      // Trailing slash normalization
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('vyavahaar://quick/mila/')),
        '/entry/new?direction=received',
      );
    });

    test('resolves all Home Screen Widget vyavahaar://widget/*?route=... URIs', () {
      final widgetRoutes = <int, String>{
        2101: '/entry/new?direction=received',
        2102: '/entry/new?direction=given',
        2103: '/scan-event',
        2104: '/counter',
        2201: '/bahi',
        2203: '/reminders',
        2204: '/bahi?direction=received',
        2206: '/bahi?direction=given',
        2208: '/nauta',
        2210: '/people',
        2301: '/event/ev_wedding_1',
        2302: '/event/new',
        2303: '/counter?eventId=ev_wedding_1',
      };

      for (final entry in widgetRoutes.entries) {
        final uri = Uri.parse(
          'vyavahaar://widget/${entry.key}?route=${Uri.encodeComponent(entry.value)}',
        );
        expect(
          resolveVyavahaarDeepLinkUri(uri),
          entry.value,
          reason: 'Widget ${entry.key} URI must resolve to ${entry.value}',
        );
      }
    });

    test('returns null for normal internal paths so GoRouter routes normally', () {
      expect(resolveVyavahaarDeepLinkUri(Uri.parse('/bahi')), isNull);
      expect(
        resolveVyavahaarDeepLinkUri(Uri.parse('/entry/new?direction=received')),
        isNull,
      );
    });

    testWidgets(
      'GoRouter handles vyavahaar://quick/mila without throwing Page Not Found',
      (tester) async {
        final db = AppDatabase.inMemory();
        final container = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activePeopleListProvider.overrideWith((_) => Stream.value(const [])),
            activeEventsListProvider.overrideWith((_) => Stream.value(const [])),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          initialLocation: 'vyavahaar://quick/mila',
          redirect: (_, state) => resolveVyavahaarDeepLinkUri(state.uri),
          routes: [
            GoRoute(
              path: '/entry/new',
              builder: (_, state) => Scaffold(
                body: Text('Entry:${state.uri.queryParameters['direction']}'),
              ),
            ),
            GoRoute(
              path: '/',
              builder: (_, __) => const Scaffold(body: Text('Home')),
            ),
          ],
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              theme: AppTheme.lightTheme,
              locale: const Locale('en'),
              supportedLocales: const [Locale('en'), Locale('hi')],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Page Not Found'), findsNothing);
        expect(find.text('Entry:received'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
        await db.close();
      },
    );
  });
}
