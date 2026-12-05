import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/entities/entities.dart';
import '../../domain/enums/transaction_enums.dart';
import '../../shared/navigation/floating_pill_tab_bar.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/ledger/presentation/ledger_screen.dart';
import '../../features/events/presentation/events_list_screen.dart';
import '../../features/events/presentation/add_event_screen.dart';
import '../../features/events/presentation/event_detail_screen.dart';
import '../../features/events/presentation/event_qr_scanner_screen.dart';
import '../../features/people/presentation/people_list_screen.dart';
import '../../features/people/presentation/add_person_screen.dart';
import '../../features/people/presentation/person_detail_screen.dart';
import '../../features/entries/presentation/add_entry_screen.dart';
import '../../features/entries/presentation/entry_detail_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/budget/presentation/budget_hub_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/more/presentation/more_screen.dart';
import '../../features/archive/presentation/archive_hub_screen.dart';
import '../../features/tools/presentation/nauta_lookup_screen.dart';
import '../../features/tools/presentation/shagun_counter_screen.dart';
import '../../features/sync/presentation/live_sync_screen.dart';
import '../../features/family_profile/presentation/family_profile_screen.dart';
import '../../features/family_profile/presentation/edit_family_profile_screen.dart';
import '../../features/reminders/presentation/reminders_screen.dart';
import '../../features/splash/presentation/splash_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../core/localization/presentation/language_selector_screen.dart';
import '../../core/localization/app_localizations.dart';
import '../../features/settings/presentation/theme_gallery_screen.dart';
import '../../features/legal/presentation/legal_content.dart';
import '../../features/legal/presentation/legal_and_support_screens.dart';
import '../../core/utils/responsive.dart';
import '../../core/shortcuts/shortcuts_sheet.dart';
import '../../shared/navigation/express_nav_rail.dart';
import '../app_providers.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'shell');

/// The 5 core navigation tab destinations
const List<TabItemData> appTabs = [
  TabItemData(
    label: AppStrings.tabHome,
    activeIcon: Icons.home,
    inactiveIcon: Icons.home_outlined,
    routePath: '/',
  ),
  TabItemData(
    label: AppStrings.tabBahi,
    activeIcon: Icons.menu_book,
    inactiveIcon: Icons.menu_book_outlined,
    routePath: '/bahi',
  ),
  TabItemData(
    label: AppStrings.tabEvents,
    activeIcon: Icons.calendar_today,
    inactiveIcon: Icons.calendar_today_outlined,
    routePath: '/events',
  ),
  TabItemData(
    label: AppStrings.tabPeople,
    activeIcon: Icons.people,
    inactiveIcon: Icons.people_outline,
    routePath: '/people',
  ),
  TabItemData(
    label: AppStrings.tabMore,
    activeIcon: Icons.more_horiz_rounded,
    inactiveIcon: Icons.more_horiz_rounded,
    routePath: '/more',
  ),
];

/// Maps custom Android App Shortcut (`vyavahaar://quick/...`) and Home Widget
/// (`vyavahaar://widget/<id>?route=...`) deep-link URIs directly to GoRouter routes.
/// Returns `null` when [uri] is already an in-app GoRouter route.
String? resolveVyavahaarDeepLinkUri(Uri uri) {
  final scheme = uri.scheme.toLowerCase();
  if (scheme.isEmpty) return null;
  if (scheme != 'vyavahaar') return null;

  final host = uri.host.toLowerCase();
  final cleanPath = uri.path.trim().replaceAll(RegExp(r'/+$'), '');

  if (host == 'quick') {
    switch (cleanPath) {
      case '/mila':
        return '/entry/new?direction=received';
      case '/diya':
        return '/entry/new?direction=given';
      case '/scan':
        return '/scan-event';
      case '/nauta':
        return '/nauta';
      case '/counter':
        return '/counter';
      case '/reminders':
        return '/reminders';
      case '/events':
        return '/events';
      case '/event/new':
        return '/event/new';
      case '/people':
        return '/people';
      case '/bahi':
        return '/bahi';
      default:
        return '/';
    }
  }

  final routeParam = uri.queryParameters['route']?.trim();
  if (routeParam != null && routeParam.isNotEmpty) {
    return routeParam.startsWith('/') ? routeParam : '/$routeParam';
  }

  if (cleanPath.isNotEmpty && cleanPath.startsWith('/')) {
    final query = uri.hasQuery ? '?${uri.query}' : '';
    return '$cleanPath$query';
  }

  return '/';
}

/// Declarative GoRouter configuration
final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/splash',
  redirect: (context, state) {
    final mapped = resolveVyavahaarDeepLinkUri(state.uri);
    if (mapped != null) return mapped;
    return null;
  },
  errorBuilder: (context, state) {
    final target = resolveVyavahaarDeepLinkUri(state.uri) ?? '/';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) {
        context.go(target);
      }
    });
    return const SizedBox.shrink();
  },
  routes: [
    // ShellRoute hosting the FloatingPillTabBar on mobile
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        final int index = _calculateSelectedIndex(state.uri.path);
        final l10n = context.l10n;
        final dynamicTabs = [
          TabItemData(
            label: l10n.tabHome,
            activeIcon: Icons.home,
            inactiveIcon: Icons.home_outlined,
            routePath: '/',
          ),
          TabItemData(
            label: l10n.tabBahi,
            activeIcon: Icons.menu_book,
            inactiveIcon: Icons.menu_book_outlined,
            routePath: '/bahi',
          ),
          TabItemData(
            label: l10n.tabEvents,
            activeIcon: Icons.calendar_today,
            inactiveIcon: Icons.calendar_today_outlined,
            routePath: '/events',
          ),
          TabItemData(
            label: l10n.tabPeople,
            activeIcon: Icons.people,
            inactiveIcon: Icons.people_outline,
            routePath: '/people',
          ),
          TabItemData(
            label: l10n.tabMore,
            activeIcon: Icons.more_horiz_rounded,
            inactiveIcon: Icons.more_horiz_rounded,
            routePath: '/more',
          ),
        ];

        final bool useRail = hasSideRail(context);

        if (useRail) {
          return Scaffold(
            body: Row(
              children: [
                ExpressNavRail(
                  currentIndex: index,
                  items: dynamicTabs,
                  onSelect: (idx) {
                    context.go(dynamicTabs[idx].routePath);
                  },
                  onOpenShortcuts: () => ShortcutsSheet.show(context),
                ),
                Expanded(child: child),
              ],
            ),
          );
        }

        return Scaffold(
          body: Stack(
            children: [
              child,
              FloatingPillTabBar(
                currentIndex: _mobileTabIndex(state.uri.path),
                items: [
                  dynamicTabs[0], // Home
                  dynamicTabs[1], // Bahi
                  dynamicTabs[3], // People
                  dynamicTabs[4], // More / Manage
                ],
                onTabSelected: (idx) {
                  const mobileRoutes = ['/', '/bahi', '/people', '/more'];
                  context.go(mobileRoutes[idx]);
                },
                onCenterAction: () => context.push('/scan-event'),
                onCenterLongPress: () => context.push('/entry/new'),
                centerIcon: Icons.qr_code_scanner_rounded,
                centerTooltip: l10n.scanEventQr,
              ),
            ],
          ),
        );
      },
      routes: [
        // Tab 1: Home Dashboard
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => NoTransitionPage(
            child: Consumer(
              builder: (context, ref, _) {
                final summaryAsync = ref.watch(dashboardSummaryProvider);
                final summary = summaryAsync.asData?.value ?? DashboardSummary.empty();

                return DashboardScreen(
                  summary: summary,
                  onNewEntry: () => context.push('/entry/new'),
                  onNewEntryReceived: () => context.push('/entry/new?direction=received'),
                  onNewEntryGiven: () => context.push('/entry/new?direction=given'),
                  onNewEvent: () => context.push('/event/new'),
                  onNewPerson: () => context.push('/person/new'),
                  onOpenSettings: () => context.push('/settings'),
                  onOpenEventDetails: (id) => context.push('/event/$id'),
                  onViewAllEntries: () => context.go('/bahi'),
                  onViewAllEvents: () => context.go('/events'),
                  onViewAllPeople: () => context.go('/people'),
                  onOpenEntryDetails: (id) => context.push('/entry/$id'),
                  onFilterMila: () => context.go('/bahi?direction=received'),
                  onFilterDiya: () => context.go('/bahi?direction=given'),
                  onOpenReminders: () => context.push('/reminders'),
                  onOpenReports: () => context.push('/reports'),
                  onOpenFamilyProfile: () => context.push('/family-profile'),
                  onSetupFamilyProfile: () => context.push('/family-profile/edit'),
                  onScanEventQr: () => context.push('/scan-event'),
                );
              },
            ),
          ),
        ),
        // Tab 2: Bahi Khata (Ledger)
        GoRoute(
          path: '/bahi',
          pageBuilder: (context, state) {
            final dirParam = state.uri.queryParameters['direction'];
            TransactionDirection? dir;
            if (dirParam == 'received' || dirParam == 'mila') {
              dir = TransactionDirection.received;
            } else if (dirParam == 'given' || dirParam == 'diya') {
              dir = TransactionDirection.given;
            }
            return NoTransitionPage(
              child: LedgerScreen(
                onNewEntry: () => context.push('/entry/new'),
                onNewEntryReceived: () => context.push('/entry/new?direction=received'),
                onNewEntryGiven: () => context.push('/entry/new?direction=given'),
                onOpenEntryDetail: (id) => context.push('/entry/$id'),
                initialDirection: dir,
              ),
            );
          },
        ),
        // Tab 3: Events (कार्यक्रम)
        GoRoute(
          path: '/events',
          pageBuilder: (context, state) => NoTransitionPage(
            child: EventsListScreen(
              onNewEvent: () => context.push('/event/new'),
              onOpenEventDetail: (id) => context.push('/event/$id'),
              onScanEventQr: () => context.push('/scan-event'),
            ),
          ),
        ),
        // Tab 4: People (लोग)
        GoRoute(
          path: '/people',
          pageBuilder: (context, state) => NoTransitionPage(
            child: PeopleListScreen(
              onNewPerson: () => context.push('/person/new'),
              onOpenPersonDetail: (id) => context.push('/person/$id'),
            ),
          ),
        ),
        // Tab 5: More (अधिक)
        GoRoute(
          path: '/more',
          pageBuilder: (context, state) => NoTransitionPage(
            child: MoreScreen(
              onOpenSettings: () => context.push('/settings'),
              onOpenReports: () => context.push('/reports'),
              onOpenReminders: () => context.push('/reminders'),
              onOpenFamilyProfile: (isEmpty) => context.push(
                isEmpty ? '/family-profile/edit' : '/family-profile',
              ),
              onOpenBudgetPlanner: () => context.push('/budget'),
            ),
          ),
        ),
      ],
    ),
    // Fullscreen Subroutes
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/entry/new',
      pageBuilder: (context, state) {
        final dirParam = state.uri.queryParameters['direction'];
        TransactionDirection? dir;
        if (dirParam != null) {
          if (dirParam == 'given' || dirParam == 'diya') {
            dir = TransactionDirection.given;
          } else if (dirParam == 'received' || dirParam == 'mila') {
            dir = TransactionDirection.received;
          }
        }
        return MaterialPage(
          key: ValueKey('entry_new_${state.uri}'),
          child: AddEntryScreen(
            initialEventId: state.uri.queryParameters['eventId'],
            initialPersonId: state.uri.queryParameters['personId'],
            initialDirection: dir,
          ),
        );
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/entry/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return EntryDetailScreen(entryId: id);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/event/new',
      builder: (context, state) => const AddEventScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/scan-event',
      builder: (context, state) => const EventQrScannerScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/event/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return EventDetailScreen(eventId: id);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/events/:id',
      redirect: (context, state) => '/event/${state.pathParameters['id']}',
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/person/new',
      builder: (context, state) => const AddPersonScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/person/:id',
      builder: (context, state) {
        final id = state.pathParameters['id']!;
        return PersonDetailScreen(personId: id);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/reports',
      builder: (context, state) => const ReportsScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/budget',
      builder: (context, state) {
        final eventId = state.uri.queryParameters['eventId'];
        final tabIdx =
            int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
        return BudgetHubScreen(initialEventId: eventId, initialTab: tabIdx);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/family-profile',
      builder: (context, state) => const FamilyProfileScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/family-profile/edit',
      builder: (context, state) => const EditFamilyProfileScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/language',
      builder: (context, state) => const LanguageSelectorScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/theme',
      builder: (context, state) => const ThemeGalleryScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/settings',
      builder: (context, state) => SettingsScreen(
        onOpenLanguageSelector: () => context.push('/language'),
        onOpenReports: () => context.push('/reports'),
        onOpenReminders: () => context.push('/reminders'),
      ),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/reminders',
      pageBuilder: (context, state) {
        final remId = state.uri.queryParameters['id'];
        return MaterialPage(
          key: ValueKey('reminders_${state.uri}'),
          child: RemindersScreen(initialReminderId: remId),
        );
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/archive',
      builder: (context, state) => const ArchiveHubScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/nauta',
      builder: (context, state) => const NautaLookupScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/counter',
      pageBuilder: (context, state) {
        final eventId = state.uri.queryParameters['eventId'];
        return MaterialPage(
          key: ValueKey('counter_${state.uri}'),
          child: ShagunCounterScreen(initialEventId: eventId),
        );
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/sync',
      builder: (context, state) => const LiveSyncScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/support',
      builder: (context, state) => const HelpSupportScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/legal',
      builder: (context, state) => const LegalHubScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/legal/:doc',
      builder: (context, state) {
        final kind = LegalDocKind.fromSlug(state.pathParameters['doc']);
        return LegalDocumentScreen(kind: kind);
      },
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      parentNavigatorKey: _rootNavigatorKey,
      path: '/onboarding',
      builder: (context, state) {
        final isFromSettings = state.uri.queryParameters['fromSettings'] == 'true';
        return OnboardingScreen(isFromSettings: isFromSettings);
      },
    ),
  ],
);

int _calculateSelectedIndex(String path) {
  if (path.startsWith('/bahi')) return 1;
  if (path.startsWith('/events')) return 2;
  if (path.startsWith('/people')) return 3;
  if (path.startsWith('/more')) return 4;
  return 0;
}

int _mobileTabIndex(String path) {
  if (path.startsWith('/bahi')) return 1;
  if (path.startsWith('/people')) return 2;
  if (path.startsWith('/more')) return 3;
  if (path.startsWith('/events')) return -1;
  return 0;
}
