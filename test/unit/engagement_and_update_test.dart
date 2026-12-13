import 'dart:ffi' hide Size;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/core/services/app_engagement_service.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/data/repositories/settings_repository.dart';
import 'package:vyavahaar/src/shared/widgets/app_engagement_dialogs.dart';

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

  group('RemoteUpdateInfo JSON & version comparison', () {
    test('parses version.json cleanly and detects available & forced updates', () {
      const jsonRaw = '''
      {
        "latestVersion": "1.0.19",
        "latestBuild": 20,
        "minSupportedBuild": 18,
        "forceUpdate": false,
        "playStoreUrl": "https://play.google.com/store/apps/details?id=com.procsctools.vyavahaar",
        "desktopReleaseUrl": "https://github.com/igjitendra/Vivah/releases/latest",
        "releaseNotesEn": "New charts & faster sync",
        "releaseNotesHi": "नए चार्ट्स व तेज़ सिंक"
      }
      ''';

      final parsed = RemoteUpdateInfo.tryParseJson(jsonRaw);
      expect(parsed, isNotNull);
      expect(parsed!.latestVersion, '1.0.19');
      expect(parsed.latestBuild, 20);
      expect(parsed.isUpdateAvailableFor(18), isTrue);
      expect(parsed.isUpdateAvailableFor(20), isFalse);
      expect(parsed.isMandatoryFor(18), isFalse);
      expect(parsed.isMandatoryFor(16), isTrue);
      expect(parsed.localizedNotes('en'), 'New charts & faster sync');
      expect(parsed.localizedNotes('hi'), 'नए चार्ट्स व तेज़ सिंक');
    });

    test('returns null safely on invalid or empty JSON', () {
      expect(RemoteUpdateInfo.tryParseJson('{broken'), isNull);
      expect(RemoteUpdateInfo.tryParseJson('{}'), isNull);
    });
  });

  group('AppEngagementNotifier review & update lifecycle', () {
    test('unlocks review popup only after >= 3 real user work actions and respects cooldown', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      final settings = DriftSettingsRepository(db);

      var clock = DateTime(2026, 12, 13, 10, 0);
      final notifier = AppEngagementNotifier(
        settings: settings,
        fetcher: () async => null,
        playUpdateChecker: ({bool immediate = false}) async => 'unavailable',
        now: () => clock,
        currentBuild: 18,
      );

      // Initial counts seen at launch do NOT trigger review immediately
      await notifier.observeSummaryCounts(entriesCount: 0, eventsCount: 0, peopleCount: 0);
      expect(notifier.state.shouldShowReviewPopup, isFalse);

      // User completes 2 actions -> still below threshold (3)
      await notifier.observeSummaryCounts(entriesCount: 1, eventsCount: 1, peopleCount: 0);
      expect(notifier.state.workActionsCount, 2);
      expect(notifier.state.shouldShowReviewPopup, isFalse);

      // User completes 3rd action -> review popup triggers!
      await notifier.observeSummaryCounts(entriesCount: 2, eventsCount: 1, peopleCount: 0);
      expect(notifier.state.workActionsCount, 3);
      expect(notifier.state.shouldShowReviewPopup, isTrue);

      // User picks "Maybe Later" -> suppressed for 14 days across new sessions
      await notifier.markReviewOutcome(ReviewPromptStatus.later);
      expect(notifier.state.shouldShowReviewPopup, isFalse);

      // Simulate restart within 14-day cooldown: does not re-trigger
      clock = clock.add(const Duration(days: 5));
      final notifier2 = AppEngagementNotifier(
        settings: settings,
        fetcher: () async => null,
        playUpdateChecker: ({bool immediate = false}) async => 'unavailable',
        now: () => clock,
        currentBuild: 18,
      );
      await notifier2.recordWorkActions(delta: 1);
      expect(notifier2.state.shouldShowReviewPopup, isFalse);

      // Simulate restart after 15 days + 1 action -> eligible again!
      clock = clock.add(const Duration(days: 10));
      final notifier3 = AppEngagementNotifier(
        settings: settings,
        fetcher: () async => null,
        playUpdateChecker: ({bool immediate = false}) async => 'unavailable',
        now: () => clock,
        currentBuild: 18,
      );
      await notifier3.recordWorkActions(delta: 1);
      expect(notifier3.state.shouldShowReviewPopup, isTrue);

      // User rates the app -> never prompts again
      await notifier3.markReviewOutcome(ReviewPromptStatus.rated);
      final notifier4 = AppEngagementNotifier(
        settings: settings,
        fetcher: () async => null,
        playUpdateChecker: ({bool immediate = false}) async => 'unavailable',
        now: () => clock.add(const Duration(days: 90)),
        currentBuild: 18,
      );
      await notifier4.recordWorkActions(delta: 5);
      expect(notifier4.state.shouldShowReviewPopup, isFalse);
    });

    test('triggers update popup when remote build > installed and respects skip unless manual/forced', () async {
      final db = AppDatabase.inMemory();
      addTearDown(db.close);
      final settings = DriftSettingsRepository(db);

      const remoteUpdate = RemoteUpdateInfo(
        latestVersion: '1.0.18',
        latestBuild: 19,
        forceUpdate: false,
        releaseNotesEn: 'Bug fixes & faster PDF export',
        releaseNotesHi: 'बग सुधार व तेज़ PDF एक्सपोर्ट',
      );

      final notifier = AppEngagementNotifier(
        settings: settings,
        fetcher: () async => remoteUpdate,
        playUpdateChecker: ({bool immediate = false}) async => 'unavailable',
        currentBuild: 18,
      );

      final found = await notifier.checkForUpdates();
      expect(found, isNotNull);
      expect(notifier.state.shouldShowUpdatePopup, isTrue);

      // User taps Later -> skipped for build 19 in automatic checks
      await notifier.skipUpdateBuild(19);
      expect(notifier.state.shouldShowUpdatePopup, isFalse);

      final notifierRestart = AppEngagementNotifier(
        settings: settings,
        fetcher: () async => remoteUpdate,
        playUpdateChecker: ({bool immediate = false}) async => 'unavailable',
        currentBuild: 18,
      );
      await notifierRestart.checkForUpdates(manual: false);
      expect(notifierRestart.state.shouldShowUpdatePopup, isFalse);

      // Manual check in Settings still shows update popup
      await notifierRestart.checkForUpdates(manual: true);
      expect(notifierRestart.state.shouldShowUpdatePopup, isTrue);
    });
  });

  group('Engagement & Update dialogs UI smoke tests', () {
    Widget wrap(Widget child) {
      return MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: child),
      );
    }

    testWidgets('VyavahaarReviewBottomSheet & VyavahaarUpdateDialog render without overflow at 360x780', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      var rated = false;
      var feedback = false;
      var later = false;

      await tester.pumpWidget(
        wrap(
          VyavahaarReviewBottomSheet(
            onRateNow: () => rated = true,
            onSendFeedback: () => feedback = true,
            onLater: () => later = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enjoying Vyavahaar?'), findsOneWidget);
      expect(find.text('Rate 5 Stars on Google Play'), findsOneWidget);

      await tester.tap(find.text('Rate 5 Stars on Google Play'));
      expect(rated, isTrue);
      await tester.tap(find.text('Give Feedback'));
      expect(feedback, isTrue);
      await tester.tap(find.text('Maybe Later'));
      expect(later, isTrue);
      expect(tester.takeException(), isNull);

      var updated = false;
      await tester.pumpWidget(
        wrap(
          VyavahaarUpdateDialog(
            update: const RemoteUpdateInfo(
              latestVersion: '1.0.18',
              latestBuild: 19,
              releaseNotesEn: 'Faster backup & Play Store review improvements.',
            ),
            currentVersionLabel: 'v1.0.17+18',
            onUpdateNow: () => updated = true,
            onLater: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('New Update Available'), findsOneWidget);
      expect(find.text('v1.0.17+18  →  v1.0.18+19'), findsOneWidget);
      await tester.tap(find.text('Update Now'));
      expect(updated, isTrue);
      expect(tester.takeException(), isNull);
    });
  });
}
