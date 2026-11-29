import 'dart:ffi' hide Size;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sqlite3/open.dart';
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/core/localization/locale_notifier.dart';
import 'package:vyavahaar/src/data/database/app_database.dart';
import 'package:vyavahaar/src/data/database/database_module.dart';
import 'package:vyavahaar/src/domain/entities/family_profile.dart';
import 'package:vyavahaar/src/features/family_profile/domain/family_relation_helper.dart';
import 'package:vyavahaar/src/features/family_profile/presentation/widgets/add_edit_member_dialog.dart';
import 'package:vyavahaar/src/features/onboarding/presentation/onboarding_screen.dart';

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

  group('FamilyRelationHelper Tests', () {
    test('includes Wife and Husband explicitly and normalizes multilingual labels', () {
      expect(FamilyRelationHelper.relationKeys, contains('wife'));
      expect(FamilyRelationHelper.relationKeys, contains('husband'));
      expect(FamilyRelationHelper.quickRelationKeys, containsAll(['wife', 'husband', 'son', 'daughter']));

      expect(FamilyRelationHelper.normalizeKey('Wife'), 'wife');
      expect(FamilyRelationHelper.normalizeKey('पत्नी'), 'wife');
      expect(FamilyRelationHelper.normalizeKey('بیوی'), 'wife');
      expect(FamilyRelationHelper.normalizeKey('Husband'), 'husband');
      expect(FamilyRelationHelper.normalizeKey('पति'), 'husband');
      expect(FamilyRelationHelper.normalizeKey('Spouse'), 'spouse');

      expect(FamilyRelationHelper.suggestedGender('wife'), 'Female');
      expect(FamilyRelationHelper.suggestedGender('husband'), 'Male');
      expect(FamilyRelationHelper.suggestedGender('daughter'), 'Female');
      expect(FamilyRelationHelper.suggestedGender('son'), 'Male');

      final hi = AppLocalizations(const Locale('hi', 'IN'));
      final en = AppLocalizations(const Locale('en', 'IN'));
      expect(FamilyRelationHelper.displayLabel('Wife', hi), 'पत्नी');
      expect(FamilyRelationHelper.displayLabel('पत्नी', en), 'Wife');
    });
  });

  group('AddEditMemberDialog Wife Option Tests', () {
    testWidgets('allows selecting Wife, auto-selects Female gender, and saves member', (tester) async {
      FamilyMember? saved;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en', 'IN'),
          theme: AppTheme.lightTheme,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('hi'), Locale('en'), Locale('ur')],
          home: Scaffold(
            body: AddEditMemberDialog(
              onSave: (m) => saved = m,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Wife'), findsWidgets);
      expect(find.text('Husband'), findsWidgets);

      await tester.enterText(find.byType(TextFormField).first, 'Sunita Sharma');
      await tester.tap(find.text('Wife').first);
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add Family Member').last);
      await tester.tap(find.text('Add Family Member').last);
      await tester.pumpAndSettle();

      expect(saved, isNotNull);
      expect(saved!.name, 'Sunita Sharma');
      expect(saved!.relationship, 'Wife');
      expect(saved!.gender, 'Female');
    });
  });

  group('OnboardingScreen Interactive Flow Tests', () {
    testWidgets('renders cleanly at 360x780, switches language live, creates family profile & members, and completes', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.inMemory();
      addTearDown(() async => db.close());

      final router = GoRouter(
        initialLocation: '/onboarding',
        routes: [
          GoRoute(
            path: '/onboarding',
            builder: (ctx, state) => const OnboardingScreen(),
          ),
          GoRoute(
            path: '/',
            builder: (ctx, state) => const Scaffold(body: Text('Dashboard Home')),
          ),
        ],
      );

      late WidgetRef capturedRef;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              final locale = ref.watch(localeProvider);
              return MaterialApp.router(
                locale: locale,
                theme: AppTheme.lightTheme,
                localizationsDelegates: const [
                  AppLocalizations.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [Locale('hi'), Locale('en'), Locale('ur')],
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Slide 1: Starts in Hindi by default & displays live language selector
      expect(find.text('व्यवहार'), findsOneWidget);
      expect(find.text('अपनी भाषा चुनें'), findsOneWidget);

      // Tap English pill -> UI translates immediately in-place
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(find.text('Vyavahaar'), findsOneWidget);
      expect(find.text('Choose Your Language'), findsOneWidget);

      // Advance to Slide 2: Family Profile setup
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Setup Your Family Profile'), findsOneWidget);

      final slide2Fields = find.byType(TextField);
      await tester.enterText(slide2Fields.at(0), 'Sharma Family');
      await tester.enterText(slide2Fields.at(1), 'Ramesh Sharma');
      await tester.enterText(slide2Fields.at(2), 'Sikar');
      await tester.enterText(slide2Fields.at(3), '9876543210');

      // Advance to Slide 3: Family Members quick add (Wife option prominent)
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Add Family Members'), findsOneWidget);
      expect(find.text('Wife'), findsWidgets);

      await tester.tap(find.text('Wife').first);
      await tester.pumpAndSettle();

      final slide3Fields = find.byType(TextField);
      await tester.enterText(slide3Fields.at(0), 'Sunita Sharma');
      await tester.ensureVisible(find.text('Add Member'));
      await tester.tap(find.text('Add Member'));
      await tester.pumpAndSettle();

      expect(find.text('Sunita Sharma'), findsOneWidget);

      // Advance to Slide 4: Summary & Finish
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Everything is Set!'), findsOneWidget);
      expect(find.textContaining('Sharma Family'), findsOneWidget);
      expect(find.textContaining('Sunita Sharma'), findsOneWidget);

      await tester.tap(find.text('Start Using App'));
      await tester.pumpAndSettle();

      expect(find.text('Dashboard Home'), findsOneWidget);

      // Verify persisted FamilyProfile + onboarding_completed flag
      final savedProfile = await capturedRef.read(familyProfileRepositoryProvider).getFamilyProfile();
      expect(savedProfile.familyName, 'Sharma Family');
      expect(savedProfile.headOfFamily, 'Ramesh Sharma');
      expect(savedProfile.nativePlace, 'Sikar');
      expect(savedProfile.primaryPhone, '9876543210');
      expect(savedProfile.members.length, 1);
      expect(savedProfile.members.first.name, 'Sunita Sharma');
      expect(savedProfile.members.first.relationship, 'Wife');
      expect(savedProfile.members.first.gender, 'Female');

      final onboardingDone = await capturedRef.read(settingsRepositoryProvider).getSetting('onboarding_completed');
      expect(onboardingDone, 'true');
    });
  });
}
