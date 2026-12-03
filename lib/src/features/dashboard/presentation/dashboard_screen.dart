import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/native_platform_service.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../reminders/data/live_notification_notifier.dart';
import '../../settings/services/backup_service.dart';
import 'widgets/dashboard_modern_sections.dart';
import 'widgets/dashboard_quick_tools.dart';

/// Theme-adaptive Modern Home Dashboard for व्यवहार (Vyavahaar).
/// Derives 100% of colors from [AppSemanticColors] and [ThemeData] across all 25 palettes.
class DashboardScreen extends ConsumerWidget {
  final DashboardSummary summary;
  final VoidCallback onNewEntry;
  final VoidCallback? onNewEntryReceived;
  final VoidCallback? onNewEntryGiven;
  final VoidCallback onNewEvent;
  final VoidCallback onNewPerson;
  final VoidCallback onOpenSettings;
  final ValueChanged<String>? onOpenEventDetails;
  final VoidCallback? onViewAllEntries;
  final VoidCallback? onViewAllEvents;
  final VoidCallback? onViewAllPeople;
  final ValueChanged<String>? onOpenEntryDetails;
  final VoidCallback? onFilterMila;
  final VoidCallback? onFilterDiya;
  final VoidCallback? onOpenReminders;
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenFamilyProfile;
  final VoidCallback? onSetupFamilyProfile;
  final VoidCallback? onScanEventQr;

  const DashboardScreen({
    super.key,
    required this.summary,
    required this.onNewEntry,
    this.onNewEntryReceived,
    this.onNewEntryGiven,
    required this.onNewEvent,
    required this.onNewPerson,
    required this.onOpenSettings,
    this.onOpenEventDetails,
    this.onViewAllEntries,
    this.onViewAllEvents,
    this.onViewAllPeople,
    this.onOpenEntryDetails,
    this.onFilterMila,
    this.onFilterDiya,
    this.onOpenReminders,
    this.onOpenReports,
    this.onOpenFamilyProfile,
    this.onSetupFamilyProfile,
    this.onScanEventQr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final db = ref.watch(databaseProvider);

    ref.watch(liveDateProvider);
    final entriesAsync = ref.watch(entriesListProvider(null));
    final eventsAsync = ref.watch(activeEventsListProvider);
    final familyProfileAsync = ref.watch(familyProfileProvider);
    final familyProfile = familyProfileAsync.value ?? const FamilyProfile();
    final splitTotals = _computeSplitTotals(entriesAsync.value ?? const []);

    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final activeEvents = eventsAsync.value ?? const <Event>[];
    final upcomingEvents = activeEvents.where((e) {
      if (e.isArchived ||
          e.status == EventStatus.cancelled ||
          e.status == EventStatus.completed) {
        return false;
      }
      final dt = DateTime.tryParse(e.eventDate);
      if (dt == null) return true;
      return !DateTime(dt.year, dt.month, dt.day).isBefore(todayMidnight);
    }).toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

    final router = GoRouter.maybeOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(
        topBackground: theme.scaffoldBackgroundColor,
        bottomBackground: theme.scaffoldBackgroundColor,
      ),
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: StreamBuilder<List<ReminderRow>>(
          stream: db.remindersDao.watchAllReminders(),
          builder: (context, reminderSnapshot) {
            final allReminders = reminderSnapshot.data ?? const <ReminderRow>[];
            final pendingReminders =
                allReminders.where((r) => !r.isCompleted).toList()
                  ..sort((a, b) => a.reminderDate.compareTo(b.reminderDate));
            final notifyPrefs = ref.watch(notificationPrefsProvider);
            final notifyNotifier = ref.read(notificationPrefsProvider.notifier);
            final backupDue = notifyNotifier.isBackupDue(
              totalEntries: summary.totalEntries,
            );

            final quickItems = <({
              IconData icon,
              String label,
              Color tint,
              VoidCallback onTap,
            })>[
              (
                icon: Icons.qr_code_scanner_rounded,
                label: l10n.tr('Scan QR', 'QR स्कैन', 'QR اسکین'),
                tint: semantic.primary,
                onTap: () => (onScanEventQr ?? () => router?.push('/scan-event'))(),
              ),
              (
                icon: Icons.post_add_rounded,
                label: l10n.quickActionEntry,
                tint: semantic.mila,
                onTap: onNewEntry,
              ),
              (
                icon: Icons.calendar_month_rounded,
                label: l10n.quickActionEvent,
                tint: semantic.diya,
                onTap: onNewEvent,
              ),
              (
                icon: Icons.person_add_alt_1_rounded,
                label: l10n.newPerson,
                tint: semantic.info,
                onTap: onNewPerson,
              ),
              (
                icon: Icons.bolt_rounded,
                label: l10n.tr('Counter', 'काउंटर', 'کاؤنٹر'),
                tint: semantic.mila,
                onTap: () => router?.push('/counter'),
              ),
              (
                icon: Icons.manage_search_rounded,
                label: l10n.tr('Nauta', 'नौटा हिसाब', 'نوتہ'),
                tint: semantic.primary,
                onTap: () => router?.push('/nauta'),
              ),
              (
                icon: Icons.picture_as_pdf_rounded,
                label: 'PDF / CSV',
                tint: semantic.warning,
                onTap: () => showQuickExportToolSheet(
                  context: context,
                  ref: ref,
                  onOpenReportsCharts: onOpenReports,
                ),
              ),
              (
                icon: Icons.folder_zip_outlined,
                label: l10n.backupShort,
                tint: semantic.secondary,
                onTap: () => showQuickBackupToolSheet(
                  context: context,
                  ref: ref,
                ),
              ),
            ];

            return _NotificationSyncBridge(
              activeEvents: activeEvents,
              reminders: allReminders,
              liveEnabled: notifyPrefs.liveCountdownEnabled,
              reminderTimes: notifyPrefs.reminderTimes,
              l10n: l10n,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 780),
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: ModernHeroHeader(
                          semantic: semantic,
                          l10n: l10n,
                          summary: summary,
                          familyProfile: familyProfile,
                          activeEventCount: activeEvents.length,
                          pendingReminderCount: pendingReminders.length,
                          onOpenReminders: onOpenReminders ?? onOpenSettings,
                          onOpenSettings: onOpenSettings,
                          onFamilyTap: familyProfile.isEmpty
                              ? (onSetupFamilyProfile ?? onOpenSettings)
                              : (onOpenFamilyProfile ?? onOpenSettings),
                          onFilterMila: onFilterMila ?? (onViewAllEntries ?? () {}),
                          onFilterDiya: onFilterDiya ?? (onViewAllEntries ?? () {}),
                          onViewAllEvents: onViewAllEvents ?? onNewEvent,
                          onViewAllPeople: onViewAllPeople ?? onNewPerson,
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          12,
                          16,
                          AppSpacing.floatingTabBottomPadding + 24,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildListDelegate([
                            ModernQuickActionsGrid(
                              semantic: semantic,
                              l10n: l10n,
                              items: quickItems,
                              onViewAll: () => showAllQuickToolsSheet(
                                context: context,
                                ref: ref,
                                onNewEntry: onNewEntry,
                                onNewEvent: onNewEvent,
                                onNewPerson: onNewPerson,
                                onOpenReports: onOpenReports,
                                onScanQr: onScanEventQr,
                              ),
                            ),
                            const SizedBox(height: 16),
                            FeaturedEventStripCard(
                              semantic: semantic,
                              l10n: l10n,
                              nextEvent: upcomingEvents.isNotEmpty
                                  ? upcomingEvents.first
                                  : null,
                              onOpenEvents: upcomingEvents.isNotEmpty &&
                                      onOpenEventDetails != null
                                  ? () => onOpenEventDetails!(
                                        upcomingEvents.first.id,
                                      )
                                  : (onViewAllEvents ?? onNewEvent),
                              onNewEvent: onNewEvent,
                            ),
                            const SizedBox(height: 14),
                            ModernCashOverviewCard(
                              semantic: semantic,
                              l10n: l10n,
                              summary: summary,
                              cashPaise: splitTotals.cashPaise,
                              giftsPaise: splitTotals.giftsPaise,
                              giftItemCount: splitTotals.giftItemCount,
                              pendingRemindersCount: pendingReminders.length,
                              onOpenReports: onOpenReports ?? () {},
                              onFilterMila: onFilterMila ?? (onViewAllEntries ?? () {}),
                              onFilterDiya: onFilterDiya ?? (onViewAllEntries ?? () {}),
                              onOpenReminders: onOpenReminders ?? onOpenSettings,
                            ),
                            const SizedBox(height: 14),
                            if (backupDue)
                              _AutoBackupReminderCard(
                                semantic: semantic,
                                l10n: l10n,
                                onBackupShare: () async {
                                  final res =
                                      await BackupService(db).createZipBackup();
                                  await notifyNotifier.markBackupCompleted();
                                  await BackupService.shareBackup(res.file);
                                },
                                onLater: () => notifyNotifier.snoozeBackupBanner(),
                              )
                            else
                              HealthStatusBanner(
                                semantic: semantic,
                                l10n: l10n,
                                pendingRemindersCount: pendingReminders.length,
                                onTap: onOpenReminders ?? onOpenSettings,
                              ),
                            const SizedBox(height: 14),
                            WeddingPlannerSpotlightCard(
                              semantic: semantic,
                              l10n: l10n,
                              onOpenBudget: () => router?.push('/budget'),
                            ),
                            const SizedBox(height: 18),
                            ModernRecentEntriesCard(
                              semantic: semantic,
                              l10n: l10n,
                              entriesAsync: entriesAsync,
                              onViewAllEntries: onViewAllEntries,
                              onOpenEntryDetails: onOpenEntryDetails,
                              onNewEntry: onNewEntry,
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  static _SplitTotals _computeSplitTotals(List<TransactionEntry> entries) {
    int cashPaise = 0;
    int giftsPaise = 0;
    int giftItemCount = 0;

    for (final entry in entries) {
      if (entry.status != TransactionStatus.recorded ||
          entry.archivedAt != null) {
        continue;
      }
      cashPaise += entry.cashAmountPaise;
      for (final item in entry.items) {
        giftItemCount++;
        giftsPaise += item.estimatedValuePaise ?? 0;
      }
    }

    return _SplitTotals(
      cashPaise: cashPaise,
      giftsPaise: giftsPaise,
      giftItemCount: giftItemCount,
    );
  }
}

class _SplitTotals {
  final int cashPaise;
  final int giftsPaise;
  final int giftItemCount;

  const _SplitTotals({
    required this.cashPaise,
    required this.giftsPaise,
    required this.giftItemCount,
  });
}

class _NotificationSyncBridge extends StatefulWidget {
  final List<Event> activeEvents;
  final List<ReminderRow> reminders;
  final bool liveEnabled;
  final Map<String, String> reminderTimes;
  final AppLocalizations l10n;
  final Widget child;

  const _NotificationSyncBridge({
    required this.activeEvents,
    required this.reminders,
    required this.liveEnabled,
    required this.reminderTimes,
    required this.l10n,
    required this.child,
  });

  @override
  State<_NotificationSyncBridge> createState() =>
      _NotificationSyncBridgeState();
}

class _NotificationSyncBridgeState extends State<_NotificationSyncBridge> {
  String _lastSig = '';

  @override
  void initState() {
    super.initState();
    _scheduleSync();
  }

  @override
  void didUpdateWidget(covariant _NotificationSyncBridge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleSync();
  }

  void _scheduleSync() {
    final sig = [
      widget.liveEnabled.toString(),
      widget.l10n.locale.languageCode,
      widget.activeEvents
          .map((e) => '${e.id}:${e.eventDate}:${e.tasks.length}')
          .join('|'),
      widget.reminders
          .map(
            (r) =>
                '${r.id}:${r.reminderDate}:${r.isCompleted}:${widget.reminderTimes[r.id] ?? '09:00'}',
          )
          .join('|'),
    ].join('::');
    if (sig == _lastSig) return;
    _lastSig = sig;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      NativePlatformService.syncEventAndReminderAlerts(
        activeEvents: widget.activeEvents,
        reminders: widget.reminders,
        l10n: widget.l10n,
        liveNotificationEnabled: widget.liveEnabled,
        reminderTimes: widget.reminderTimes,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Compact Smart Auto-Backup Reminder Card (shown when backup is >= 7 days old).
class _AutoBackupReminderCard extends StatefulWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final Future<void> Function() onBackupShare;
  final VoidCallback onLater;

  const _AutoBackupReminderCard({
    required this.semantic,
    required this.l10n,
    required this.onBackupShare,
    required this.onLater,
  });

  @override
  State<_AutoBackupReminderCard> createState() =>
      _AutoBackupReminderCardState();
}

class _AutoBackupReminderCardState extends State<_AutoBackupReminderCard> {
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    final semantic = widget.semantic;
    final l10n = widget.l10n;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: semantic.warningContainer,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: semantic.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.backup_outlined, size: 20, color: semantic.warning),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              l10n.backupDueLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: semantic.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: widget.onLater,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              l10n.backupRemindLater,
              style: TextStyle(fontSize: 11.5, color: semantic.textSecondary),
            ),
          ),
          const SizedBox(width: 4),
          ElevatedButton(
            onPressed: _running
                ? null
                : () async {
                    setState(() => _running = true);
                    try {
                      await widget.onBackupShare();
                    } finally {
                      if (mounted) setState(() => _running = false);
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.warning,
              foregroundColor: semantic.onVibrant,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _running
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: semantic.onVibrant,
                    ),
                  )
                : Text(
                    l10n.backupShareBtn,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
