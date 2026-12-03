import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_providers.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/express_type.dart';
import '../../../core/theme/ui_preferences_notifier.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../domain/entities/family_profile.dart';
import '../../../shared/widgets/express_settings_kit.dart';
import '../../../shared/widgets/express_shapes.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../../shared/widgets/profile_share_actions.dart';
import '../../archive/presentation/archive_providers.dart';
import '../../budget/domain/budget_models.dart';
import '../../budget/presentation/budget_providers.dart';
import '../../legal/presentation/legal_and_support_screens.dart';
import '../../settings/presentation/settings_subpages.dart';
import '../../sync/presentation/live_sync_screen.dart';
import '../../sync/services/local_sync_notifier.dart';

/// Clean Manage / More Hub screen modeled with sleek grouped card sections,
/// pastel icon badges, top Family Hero banner, and bottom version stamp.
class MoreScreen extends ConsumerWidget {
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenReports;
  final VoidCallback onOpenReminders;
  final ValueChanged<bool> onOpenFamilyProfile;
  final VoidCallback? onOpenBudgetPlanner;
  final VoidCallback? onOpenArchive;

  const MoreScreen({
    super.key,
    required this.onOpenSettings,
    required this.onOpenReports,
    required this.onOpenReminders,
    required this.onOpenFamilyProfile,
    this.onOpenBudgetPlanner,
    this.onOpenArchive,
  });

  void _pushOrNavigate(BuildContext context, String route, Widget fallback) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => fallback),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final isExpress = uiPrefs.isExpressStyle;
    final familyProfile =
        ref.watch(familyProfileProvider).value ?? const FamilyProfile();
    final pendingCount = ref.watch(pendingRemindersCountProvider).value ?? 0;
    final archivedCount = ref.watch(archivedTotalCountProvider);
    final syncState = ref.watch(localSyncProvider);
    final budgetSnapshot = ref.watch(budgetDashboardProvider).asData?.value;
    final budgetStats = budgetSnapshot == null
        ? const BudgetOverviewStats()
        : BudgetCalculations.summarize(
            categories: budgetSnapshot.categories,
            expenses: budgetSnapshot.expenses,
            arrangements: budgetSnapshot.arrangements,
          );

    return CompactDensity(
      isCompact: uiPrefs.compactMode,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            l10n.moreTitle,
            style: TextStyle(
              color: semantic.textPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 22,
              letterSpacing: -0.3,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          toolbarHeight: isExpress ? 54 : kToolbarHeight,
          shape: const Border(),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: _HeaderSettingsAction(
                  label: l10n.tabSettings,
                  tooltip: l10n.settingsTitle,
                  showLabel: isExpress,
                  semantic: semantic,
                  onTap: onOpenSettings,
                ),
              ),
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                6,
                16,
                AppSpacing.floatingTabBottomPadding + 28,
              ),
              children: [
                // 1. Top Gradient Identity Banner (Profile Hero)
                ExpressReveal(
                  index: 0,
                  child: _FamilyBannerCard(
                    semantic: semantic,
                    l10n: l10n,
                    profile: familyProfile,
                    isExpress: isExpress,
                    onTap: () => onOpenFamilyProfile(familyProfile.isEmpty),
                    onTapQrShare: familyProfile.isEmpty
                        ? null
                        : () => ProfileShareActions.showFamilyProfileShareSheet(
                              context,
                              familyProfile,
                            ),
                  ),
                ),

                SizedBox(height: uiPrefs.compactMode ? 10 : 12),

                // 2. Highlighted Budget & Returnable Funds Planner Card
                ExpressReveal(
                  index: 1,
                  child: _FeaturedBudgetCard(
                    semantic: semantic,
                    l10n: l10n,
                    stats: budgetStats,
                    isExpress: isExpress,
                    compact: uiPrefs.compactMode,
                    onTap: onOpenBudgetPlanner ?? () => context.push('/budget'),
                  ),
                ),

                SizedBox(height: uiPrefs.compactMode ? 12 : 14),

                // 3. Clean Grouped Card 1: Ceremonies, Tools, Reports & Reminders
                ExpressReveal(
                  index: 2,
                  child: _ManageGroupedCard(
                    semantic: semantic,
                    isExpress: isExpress,
                    rows: [
                      _ManageRowData(
                        icon: Icons.celebration_rounded,
                        tint: semantic.primary,
                        title: l10n.tabEvents,
                        onTap: () {
                          final router = GoRouter.maybeOf(context);
                          router?.go('/events');
                        },
                      ),
                      _ManageRowData(
                        icon: Icons.insights_rounded,
                        tint: semantic.warning,
                        title: l10n.reportsAndExports,
                        trailingText: 'PDF / CSV',
                        onTap: onOpenReports,
                      ),
                      _ManageRowData(
                        icon: Icons.notifications_active_outlined,
                        tint: semantic.diya,
                        title: l10n.reminders,
                        trailingText:
                            pendingCount > 0 ? '$pendingCount ${l10n.pending}' : null,
                        trailingHighlight: pendingCount > 0,
                        onTap: onOpenReminders,
                      ),
                      _ManageRowData(
                        icon: Icons.bolt_rounded,
                        tint: semantic.mila,
                        title: l10n.shagunCounterTitle,
                        onTap: () {
                          final router = GoRouter.maybeOf(context);
                          router?.push('/counter');
                        },
                      ),
                      _ManageRowData(
                        icon: Icons.manage_search_rounded,
                        tint: semantic.info,
                        title: l10n.nautaLookupShort,
                        onTap: () {
                          final router = GoRouter.maybeOf(context);
                          router?.push('/nauta');
                        },
                      ),
                    ],
                  ),
                ),

                SizedBox(height: uiPrefs.compactMode ? 10 : 12),

                // 4. Clean Grouped Card 2: Sync & Archive
                ExpressReveal(
                  index: 3,
                  child: _ManageGroupedCard(
                    semantic: semantic,
                    isExpress: isExpress,
                    rows: [
                      _ManageRowData(
                        icon: syncState.isActive
                            ? Icons.sync_rounded
                            : Icons.devices_rounded,
                        tint: syncState.isActive ? semantic.mila : semantic.primary,
                        title: l10n.liveSyncTitle,
                        trailingText: syncState.isActive
                            ? '${syncState.peers.isNotEmpty ? syncState.peers.length : 1} ${l10n.tr('Active', 'सक्रिय', 'فعال')}'
                            : null,
                        trailingHighlight: syncState.isActive,
                        onTap: () => _pushOrNavigate(
                          context,
                          '/sync',
                          const LiveSyncScreen(),
                        ),
                      ),
                      _ManageRowData(
                        icon: Icons.inventory_2_outlined,
                        tint: semantic.info,
                        title: l10n.tr('Archive', 'आर्काइव', 'آرکائیو'),
                        trailingText:
                            archivedCount > 0 ? '$archivedCount' : null,
                        onTap: onOpenArchive ?? () => context.push('/archive'),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: uiPrefs.compactMode ? 10 : 12),

                // 5. Clean Grouped Card 3: Support, Legal & App Settings
                ExpressReveal(
                  index: 4,
                  child: _ManageGroupedCard(
                    semantic: semantic,
                    isExpress: isExpress,
                    rows: [
                      _ManageRowData(
                        icon: Icons.support_agent_rounded,
                        tint: semantic.primary,
                        title: l10n.helpSupportTitle,
                        onTap: () => _pushOrNavigate(
                          context,
                          '/support',
                          const HelpSupportScreen(),
                        ),
                      ),
                      _ManageRowData(
                        icon: Icons.policy_outlined,
                        tint: semantic.info,
                        title: l10n.legalPoliciesTitle,
                        onTap: () => _pushOrNavigate(
                          context,
                          '/legal',
                          const LegalHubScreen(),
                        ),
                      ),
                      _ManageRowData(
                        icon: Icons.tune_rounded,
                        tint: semantic.secondary,
                        title: l10n.settingsTitle,
                        onTap: onOpenSettings,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // Centered Version Stamp matching Manage clean footer
                Center(
                  child: Text(
                    '${l10n.appName} • $kVyavahaarAppVersion',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: semantic.textSecondary.withValues(alpha: 0.7),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ManageRowData {
  final IconData icon;
  final Color tint;
  final String title;
  final String? trailingText;
  final bool trailingHighlight;
  final VoidCallback onTap;

  const _ManageRowData({
    required this.icon,
    required this.tint,
    required this.title,
    this.trailingText,
    this.trailingHighlight = false,
    required this.onTap,
  });
}

/// Clean rounded grouped card with pastel square icon badges and crisp hairlines.
class _ManageGroupedCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final bool isExpress;
  final List<_ManageRowData> rows;

  const _ManageGroupedCard({
    required this.semantic,
    required this.isExpress,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    final radius = isExpress ? 20.0 : 16.0;
    return Material(
      color: semantic.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: semantic.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 0.7,
                indent: 60,
                endIndent: 14,
                color: semantic.cardBorder.withValues(alpha: 0.8),
              ),
            InkWell(
              onTap: rows[i].onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: rows[i].tint.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(rows[i].icon, size: 18, color: rows[i].tint),
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        rows[i].title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: semantic.textPrimary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (rows[i].trailingText != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: rows[i].trailingHighlight
                            ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2)
                            : EdgeInsets.zero,
                        decoration: rows[i].trailingHighlight
                            ? BoxDecoration(
                                color: rows[i].tint.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              )
                            : null,
                        child: Text(
                          rows[i].trailingText!,
                          style: TextStyle(
                            color: rows[i].trailingHighlight
                                ? rows[i].tint
                                : semantic.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 19,
                      color: semantic.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderSettingsAction extends StatelessWidget {
  final String label;
  final String tooltip;
  final bool showLabel;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _HeaderSettingsAction({
    required this.label,
    required this.tooltip,
    required this.showLabel,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ExpressSquish(
        scale: 0.94,
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: showLabel ? 12 : 9,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.settings_outlined,
                size: 18,
                color: semantic.textPrimary,
              ),
              if (showLabel) ...[
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: semantic.textPrimary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FamilyBannerCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final FamilyProfile profile;
  final bool isExpress;
  final VoidCallback onTap;
  final VoidCallback? onTapQrShare;

  const _FamilyBannerCard({
    required this.semantic,
    required this.l10n,
    required this.profile,
    required this.isExpress,
    required this.onTap,
    this.onTapQrShare,
  });

  @override
  Widget build(BuildContext context) {
    final String title = profile.isEmpty
        ? l10n.setupFamilyProfile
        : (profile.familyName.trim().isNotEmpty
            ? profile.familyName.trim()
            : profile.headOfFamily.trim());
    final String subtitle = profile.isEmpty
        ? l10n.setupFamilyProfileSubtitle
        : '${profile.members.length} ${l10n.familyMembers}'
            '${profile.nativePlace.trim().isNotEmpty ? ' • ${profile.nativePlace.trim()}' : ''}';

    return ExpressSquish(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [semantic.heroStart, semantic.heroEnd],
          ),
          borderRadius: BorderRadius.circular(isExpress ? 20 : 16),
          boxShadow: [
            BoxShadow(
              color: semantic.shadow,
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: semantic.onHero.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: semantic.onHero.withValues(alpha: 0.34),
                ),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                color: semantic.onHero,
                size: 22,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: semantic.onHero,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: semantic.onHeroMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTapQrShare != null) ...[
              const SizedBox(width: 6),
              Material(
                color: semantic.onHero.withValues(alpha: 0.16),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onTapQrShare,
                  child: Tooltip(
                    message: l10n.qrSharePillLabel,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.qr_code_2_rounded,
                        size: 18,
                        color: semantic.onHero,
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(width: 8),
            Icon(
              Icons.edit_outlined,
              size: 17,
              color: semantic.onHero,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedBudgetCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final BudgetOverviewStats stats;
  final bool isExpress;
  final bool compact;
  final VoidCallback onTap;

  const _FeaturedBudgetCard({
    required this.semantic,
    required this.l10n,
    required this.stats,
    required this.isExpress,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasBudgetMetrics = stats.plannedBudgetPaise > 0 ||
        stats.totalPaidPaise > 0 ||
        stats.totalBorrowRemainingPaise > 0;

    return ExpressSquish(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(compact ? 14 : 15),
        decoration: BoxDecoration(
          color: semantic.cardBg,
          borderRadius: BorderRadius.circular(isExpress ? 20 : 16),
          border: Border.all(
            color: semantic.primary.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExpressBlob(
                  size: 42,
                  color: semantic.primary.withValues(alpha: isDark ? 0.22 : 0.13),
                  shape: ExpressShape.cookie,
                  child: Icon(
                    Icons.account_balance_wallet_rounded,
                    size: 20,
                    color: semantic.primary,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.budgetPlannerTitle,
                        style: ExpressType.titleMedium(
                          color: semantic.textPrimary,
                          weight: FontWeight.w800,
                        ).copyWith(fontSize: 15.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.budgetPlannerSubtitle,
                        style: ExpressType.bodySmall(
                          color: semantic.textSecondary,
                          weight: FontWeight.w500,
                        ).copyWith(fontSize: 12),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: semantic.textSecondary,
                ),
              ],
            ),
            if (hasBudgetMetrics) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                thickness: 0.8,
                color: semantic.cardBorder.withValues(alpha: 0.85),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _BudgetStatCell(
                    label: l10n.plannedBudgetLabel,
                    value: CurrencyUtils.formatPaise(stats.plannedBudgetPaise),
                    color: semantic.textPrimary,
                    semantic: semantic,
                  ),
                  _BudgetStatDivider(semantic: semantic),
                  _BudgetStatCell(
                    label: l10n.totalPaidOutLabel,
                    value: CurrencyUtils.formatPaise(stats.totalPaidPaise),
                    color: semantic.info,
                    semantic: semantic,
                  ),
                  _BudgetStatDivider(semantic: semantic),
                  _BudgetStatCell(
                    label: l10n.returnRemainingLabel,
                    value: CurrencyUtils.formatPaise(stats.totalBorrowRemainingPaise),
                    color: stats.totalBorrowRemainingPaise > 0
                        ? semantic.warning
                        : semantic.mila,
                    semantic: semantic,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BudgetStatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final AppSemanticColors semantic;

  const _BudgetStatCell({
    required this.label,
    required this.value,
    required this.color,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: semantic.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetStatDivider extends StatelessWidget {
  final AppSemanticColors semantic;

  const _BudgetStatDivider({required this.semantic});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 28,
      color: semantic.cardBorder.withValues(alpha: 0.75),
    );
  }
}
