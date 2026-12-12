import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'router/app_router.dart';
import 'app_providers.dart';
import 'theme/app_theme.dart';
import '../core/constants/app_strings.dart';
import '../core/services/native_platform_service.dart';
import '../core/services/widget_sync_service.dart';
import '../core/utils/platform_capabilities.dart';
import '../core/theme/theme_notifier.dart';
import '../core/theme/ui_preferences_notifier.dart';
import '../core/localization/locale_notifier.dart';
import '../core/localization/language_registry.dart';
import '../core/localization/app_localizations.dart';
import '../core/shortcuts/app_shortcuts.dart';
import '../core/shortcuts/shortcuts_sheet.dart';
import '../features/reminders/data/live_notification_notifier.dart';
import '../features/security/data/app_lock_notifier.dart';
import '../features/security/presentation/app_lock_screen.dart';
import '../features/settings/services/desktop_auto_backup_service.dart';

/// Root Application Widget for व्यवहार (Vyavahaar) with dynamic Light/Dark/Auto theme support,
/// complete Indian Multilingual Localization (English + 22 Scheduled Languages), and PC desktop shortcuts.
class VyavahaarApp extends ConsumerStatefulWidget {
  const VyavahaarApp({super.key});

  @override
  ConsumerState<VyavahaarApp> createState() => _VyavahaarAppState();
}

class _VyavahaarAppState extends ConsumerState<VyavahaarApp>
    with WidgetsBindingObserver {
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AppShortcuts.install();
    AppShortcuts.addListener(_handleShortcut);
    NativePlatformService.registerNotificationRouteListener((route, isQuickIsolated) {
      final currentUri =
          appRouter.routerDelegate.currentConfiguration.uri.toString();
      if (currentUri == route) return;
      if (isQuickIsolated && route != '/') {
        appRouter.go(route);
        return;
      }
      appRouter.push(route);
    });
    Future.microtask(() {
      if (!mounted) return;
      ref
          .read(notificationPrefsProvider.notifier)
          .applyPendingNativeSnoozes(ref.read(databaseProvider));
      if (PlatformCapabilities.isDesktop) {
        ref.read(desktopAutoBackupProvider.notifier).maybeRunScheduledAutoBackup();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    AppShortcuts.removeListener(_handleShortcut);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      ref
          .read(notificationPrefsProvider.notifier)
          .applyPendingNativeSnoozes(ref.read(databaseProvider));
      final paused = _pausedAt;
      _pausedAt = null;
      if (paused != null &&
          DateTime.now().difference(paused).inSeconds >= 15) {
        ref.read(appLockProvider.notifier).lockIfEnabled();
      }
    }
  }

  void _handleShortcut(AppShortcut shortcut) {
    switch (shortcut) {
      case AppShortcut.tab1:
        appRouter.go('/');
        break;
      case AppShortcut.tab2:
        appRouter.go('/bahi');
        break;
      case AppShortcut.tab3:
        appRouter.go('/events');
        break;
      case AppShortcut.tab4:
        appRouter.go('/people');
        break;
      case AppShortcut.tab5:
        appRouter.go('/more');
        break;
      case AppShortcut.newEntry:
        appRouter.push('/entry/new');
        break;
      case AppShortcut.search:
        appRouter.go('/bahi');
        break;
      case AppShortcut.settings:
        appRouter.push('/settings');
        break;
      case AppShortcut.shortcutsHelp:
        final ctx = appRouter.routerDelegate.navigatorKey.currentContext;
        if (ctx != null) ShortcutsSheet.show(ctx);
        break;
      case AppShortcut.escape:
        if (appRouter.canPop()) appRouter.pop();
        break;
      case AppShortcut.refresh:
        HapticFeedback.lightImpact();
        ref.invalidate(dashboardSummaryProvider);
        ref.invalidate(entriesListProvider(null));
        ref.invalidate(activeEventsListProvider);
        ref.invalidate(activePeopleListProvider);
        ref.invalidate(activeFamiliesListProvider);
        ref.invalidate(familyProfileProvider);
        ref.invalidate(pendingRemindersCountProvider);
        break;
      case AppShortcut.toggleFullscreen:
        DesktopWindowService.toggleFullscreen();
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(widgetSyncProvider);
    final themeState = ref.watch(themeProvider);
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final activeLocale = ref.watch(localeProvider);
    final lockState = ref.watch(appLockProvider);
    final allLanguages = LanguageRegistry.instance.getAllLanguages();
    final supportedLocales = allLanguages.map((lang) => lang.locale).toSet().toList();

    return MaterialApp.router(
      title: activeLocale.languageCode == 'en' ? AppStrings.appNameEnglish : AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        dragDevices: PointerDeviceKind.values.toSet(),
      ),
      themeMode: themeState.themeMode,
      theme: AppTheme.fromPalette(themeState.lightPalette, locale: activeLocale),
      darkTheme: AppTheme.fromPalette(themeState.darkPalette, locale: activeLocale),
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final activeTheme = Theme.of(context);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayStyleFor(
            topBackground: activeTheme.scaffoldBackgroundColor,
            bottomBackground: activeTheme.scaffoldBackgroundColor,
          ),
          child: MediaQuery(
            data: mq.copyWith(
              disableAnimations: mq.disableAnimations || !uiPrefs.animationsEnabled,
            ),
            child: Stack(
              children: [
                child ?? const SizedBox.shrink(),
                if (lockState.isLocked)
                  const Positioned.fill(
                    child: AppLockScreen(),
                  ),
              ],
            ),
          ),
        );
      },
      routerConfig: appRouter,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: supportedLocales,
      locale: activeLocale,
    );
  }
}
