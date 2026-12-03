import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../data/database/app_database.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/enums/transaction_enums.dart';
import '../../../../shared/widgets/app_logo.dart';
import '../../../../shared/widgets/express_squish.dart';

/// Top minimalist header bar + vibrant gradient Hero Card modeled cleanly after
/// modern ledger dashboards while strictly preserving Vyavahaar themes & Mila/Diya rules.
class ModernHeroHeader extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final DashboardSummary summary;
  final FamilyProfile familyProfile;
  final int activeEventCount;
  final int pendingReminderCount;
  final VoidCallback onOpenReminders;
  final VoidCallback onOpenSettings;
  final VoidCallback onFamilyTap;
  final VoidCallback onFilterMila;
  final VoidCallback onFilterDiya;
  final VoidCallback onViewAllEvents;
  final VoidCallback onViewAllPeople;

  const ModernHeroHeader({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.summary,
    required this.familyProfile,
    required this.activeEventCount,
    required this.pendingReminderCount,
    required this.onOpenReminders,
    required this.onOpenSettings,
    required this.onFamilyTap,
    required this.onFilterMila,
    required this.onFilterDiya,
    required this.onViewAllEvents,
    required this.onViewAllPeople,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final localeCode = l10n.locale.languageCode;
    final todayShort = AppDateUtils.getLiveTodayHeaderString(localeCode);

    final familyChipLabel = familyProfile.isEmpty
        ? l10n.setupFamilyProfile
        : (familyProfile.familyName.trim().isNotEmpty
            ? familyProfile.familyName.trim()
            : familyProfile.headOfFamily.trim());

    return Padding(
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 6),
      child: Column(
        children: [
          // 1. Minimal Top Bar: Brand pill left, Settings & Bell badge right
          Row(
            children: [
              ExpressSquish(
                scale: 0.94,
                onTap: onFamilyTap,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: semantic.primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: semantic.primary.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppSymbol(
                        size: 20,
                        pageColor: semantic.primary,
                        checkmarkColor: semantic.mila,
                        accentColor: semantic.primary,
                        useAssetFallback: false,
                      ),
                      const SizedBox(width: 7),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 165),
                        child: Text(
                          l10n.appName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: semantic.textPrimary,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              _TopCircleAction(
                icon: Icons.settings_outlined,
                semantic: semantic,
                onTap: onOpenSettings,
                tooltip: l10n.settingsTitle,
              ),
              const SizedBox(width: 8),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  _TopCircleAction(
                    icon: Icons.notifications_none_rounded,
                    semantic: semantic,
                    onTap: onOpenReminders,
                    tooltip: l10n.reminders,
                  ),
                  if (pendingReminderCount > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                        constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                        decoration: BoxDecoration(
                          color: semantic.diya,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            pendingReminderCount > 99 ? '99+' : '$pendingReminderCount',
                            style: TextStyle(
                              color: semantic.onVibrant,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // 2. Vibrant Gradient Hero Card
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [semantic.heroStart, semantic.heroEnd],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: semantic.shadow,
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _HeroMotifPainter(accentColor: semantic.heroHighlight),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.tr('Today', 'आज का सार', 'آج کا خلاصہ'),
                                    style: TextStyle(
                                      color: semantic.onHero,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    todayShort,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: semantic.onHeroMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ExpressSquish(
                              scale: 0.94,
                              onTap: onFamilyTap,
                              child: Container(
                                constraints: const BoxConstraints(maxWidth: 150),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: semantic.heroHighlight.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: semantic.heroHighlight.withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.home_rounded,
                                      size: 13,
                                      color: semantic.onHero,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        familyChipLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: semantic.onHero,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: semantic.onHero.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            l10n.received,
                            style: TextStyle(
                              color: semantic.onHero,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: onFilterMila,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  CurrencyUtils.formatPaise(summary.totalMilaPaise),
                                  style: TextStyle(
                                    color: semantic.onHero,
                                    fontSize: 30,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.6,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                              ),
                              Text(
                                '${l10n.entryCount(summary.totalEntries)} • ${l10n.recordedSoFar}',
                                style: TextStyle(
                                  color: semantic.onHeroMuted,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Bottom 3 translucent glass metric mini-cards
                        Row(
                          children: [
                            Expanded(
                              child: _HeroGlassPill(
                                icon: Icons.arrow_upward_rounded,
                                label: l10n.given,
                                value: CurrencyUtils.formatPaise(summary.totalDiyaPaise),
                                semantic: semantic,
                                onTap: onFilterDiya,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _HeroGlassPill(
                                icon: Icons.celebration_rounded,
                                label: l10n.tabEvents,
                                value: '$activeEventCount',
                                semantic: semantic,
                                onTap: onViewAllEvents,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _HeroGlassPill(
                                icon: Icons.groups_rounded,
                                label: l10n.tabPeople,
                                value: '${summary.totalPeople}',
                                semantic: semantic,
                                onTap: onViewAllPeople,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopCircleAction extends StatelessWidget {
  final IconData icon;
  final AppSemanticColors semantic;
  final VoidCallback onTap;
  final String tooltip;

  const _TopCircleAction({
    required this.icon,
    required this.semantic,
    required this.onTap,
    required this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ExpressSquish(
        scale: 0.92,
        onTap: onTap,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: semantic.cardBg,
            shape: BoxShape.circle,
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Icon(icon, size: 20, color: semantic.textPrimary),
        ),
      ),
    );
  }
}

class _HeroGlassPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _HeroGlassPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ExpressSquish(
      scale: 0.95,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: semantic.onHero.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: semantic.onHero.withValues(alpha: 0.16)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: semantic.onHero.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 13, color: semantic.onHero),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.onHeroMuted,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      value,
                      style: TextStyle(
                        color: semantic.onHero,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroMotifPainter extends CustomPainter {
  final Color accentColor;
  const _HeroMotifPainter({required this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()
      ..color = accentColor.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = accentColor.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // Soft celebratory mandap / pavilion arch motif on top-right
    final cx = size.width - 54;
    const cy = 62.0;
    canvas.drawCircle(Offset(cx, cy), 44, fill);
    canvas.drawCircle(Offset(size.width - 24, 24), 22, fill);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 8), width: 66, height: 42),
        const Radius.circular(10),
      ),
      stroke,
    );
    final roof = Path()
      ..moveTo(cx - 40, cy - 12)
      ..lineTo(cx, cy - 34)
      ..lineTo(cx + 40, cy - 12)
      ..close();
    canvas.drawPath(roof, fill);
  }

  @override
  bool shouldRepaint(covariant _HeroMotifPainter old) => old.accentColor != accentColor;
}

/// Crisp 4x2 Quick Actions grid modeled cleanly after Image 1's rounded icon boxes.
class ModernQuickActionsGrid extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final VoidCallback onViewAll;
  final List<({IconData icon, String label, Color tint, VoidCallback onTap})> items;

  const ModernQuickActionsGrid({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.onViewAll,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.quickActions,
                style: TextStyle(
                  color: semantic.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ExpressSquish(
              scale: 0.94,
              onTap: onViewAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  l10n.viewAll,
                  style: TextStyle(
                    color: semantic.primary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 12,
            crossAxisSpacing: 10,
            childAspectRatio: 0.88,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return ExpressSquish(
              scale: 0.93,
              onTap: item.onTap,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: semantic.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: semantic.cardBorder),
                    ),
                    child: Icon(
                      item.icon,
                      size: 24,
                      color: item.tint,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Compact Next Event / Ceremony banner strip (like Image 1's `Invoices` CTA card).
class FeaturedEventStripCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final Event? nextEvent;
  final VoidCallback onOpenEvents;
  final VoidCallback onNewEvent;

  const FeaturedEventStripCard({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.nextEvent,
    required this.onOpenEvents,
    required this.onNewEvent,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);
    final dt = nextEvent != null
        ? AppDateUtils.parseToLocalDate(nextEvent!.eventDate)
        : null;
    final daysLeft = dt != null
        ? DateTime(dt.year, dt.month, dt.day).difference(todayMidnight).inDays
        : null;

    final title = nextEvent != null ? nextEvent!.title : l10n.upcomingEvents;
    final subtitle = nextEvent != null && daysLeft != null
        ? '${AppDateUtils.formatLocalizedDate(nextEvent!.eventDate, l10n.locale.languageCode)} • ${l10n.daysLeftLabel(daysLeft)}'
        : l10n.tr('Plan your next ceremony & guest list', 'नया शादी या पारिवारिक कार्यक्रम जोड़ें', 'نئی تقریب اور مہمانوں کا منصوبہ بنائیں');

    return ExpressSquish(
      scale: 0.98,
      onTap: onOpenEvents,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: semantic.cardBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: semantic.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: semantic.primary.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.celebration_rounded,
                size: 20,
                color: semantic.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: semantic.primary,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onNewEvent,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Icon(Icons.add_rounded, color: semantic.onVibrant, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered Analytics Comparison Card (modeled after Image 1's monthly GST split card,
/// strictly presenting Mila vs Diya separately without netting, plus Cash & Gifts breakdown).
class ModernCashOverviewCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final DashboardSummary summary;
  final int cashPaise;
  final int giftsPaise;
  final int giftItemCount;
  final int pendingRemindersCount;
  final VoidCallback onOpenReports;
  final VoidCallback onFilterMila;
  final VoidCallback onFilterDiya;
  final VoidCallback onOpenReminders;

  const ModernCashOverviewCard({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.summary,
    required this.cashPaise,
    required this.giftsPaise,
    required this.giftItemCount,
    required this.pendingRemindersCount,
    required this.onOpenReports,
    required this.onFilterMila,
    required this.onFilterDiya,
    required this.onOpenReminders,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
    final monthTag = months[now.month - 1];

    final mila = summary.totalMilaPaise;
    final diya = summary.totalDiyaPaise;
    final combined = mila + diya;
    final int milaFlex = combined == 0 ? 1 : (mila * 100 ~/ combined).clamp(8, 92);
    final int diyaFlex = combined == 0 ? 1 : (100 - milaFlex).clamp(8, 92);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: semantic.cardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: semantic.primary.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  monthTag,
                  style: TextStyle(
                    color: semantic.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    l10n.tr('Bahi Summary', 'व्यवहार सार', 'بہی خلاصہ'),
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              if (pendingRemindersCount > 0) ...[
                ExpressSquish(
                  scale: 0.94,
                  onTap: onOpenReminders,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: semantic.warningContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 13, color: semantic.warning),
                        const SizedBox(width: 3),
                        Text(
                          '$pendingRemindersCount',
                          style: TextStyle(
                            color: semantic.warning,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              ExpressSquish(
                scale: 0.92,
                onTap: onOpenReports,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: semantic.primary.withValues(alpha: 0.13),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.bar_chart_rounded, size: 17, color: semantic.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              CurrencyUtils.formatPaise(cashPaise),
              style: TextStyle(
                color: semantic.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${l10n.cash} • ${l10n.received} & ${l10n.given}',
            style: TextStyle(
              color: semantic.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),

          // Proportional Split Bar (Mila vs Diya)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 8,
              child: Row(
                children: [
                  Expanded(
                    flex: milaFlex,
                    child: Container(color: semantic.mila),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: diyaFlex,
                    child: Container(color: semantic.diya),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Two comparison boxes (Mila vs Diya)
          Row(
            children: [
              Expanded(
                child: ExpressSquish(
                  scale: 0.96,
                  onTap: onFilterMila,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.milaContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: semantic.milaBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.received,
                          style: TextStyle(
                            color: semantic.mila,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            CurrencyUtils.formatPaise(summary.totalMilaPaise),
                            style: TextStyle(
                              color: semantic.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ExpressSquish(
                  scale: 0.96,
                  onTap: onFilterDiya,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.diyaContainer,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: semantic.diyaBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.given,
                          style: TextStyle(
                            color: semantic.diya,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            CurrencyUtils.formatPaise(summary.totalDiyaPaise),
                            style: TextStyle(
                              color: semantic.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Footer meta strip (Gifts value + Total Entries)
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.card_giftcard_rounded, size: 16, color: semantic.giftAccent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            giftsPaise > 0
                                ? CurrencyUtils.formatPaise(giftsPaise)
                                : '$giftItemCount ${l10n.itemsCountSuffix}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: semantic.textPrimary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            l10n.giftsLabel,
                            style: TextStyle(
                              color: semantic.textSecondary,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ExpressSquish(
                  scale: 0.96,
                  onTap: onOpenReminders,
                  child: Row(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 16, color: semantic.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$pendingRemindersCount',
                              style: TextStyle(
                                color: semantic.textPrimary,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              l10n.reminders,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 10.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Green status health strip (`You're all caught up >`).
class HealthStatusBanner extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final int pendingRemindersCount;
  final VoidCallback onTap;

  const HealthStatusBanner({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.pendingRemindersCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasDue = pendingRemindersCount > 0;
    final tint = hasDue ? semantic.warning : semantic.mila;
    final container = hasDue ? semantic.warningContainer : semantic.milaContainer;
    final border = hasDue ? semantic.warning.withValues(alpha: 0.35) : semantic.milaBorder;

    return ExpressSquish(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: container,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasDue ? Icons.notifications_active_rounded : Icons.check_circle_outline_rounded,
                size: 18,
                color: tint,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasDue
                        ? '$pendingRemindersCount ${l10n.pending} ${l10n.reminders}'
                        : l10n.tr("You're all caught up", 'सब कुछ अप-टू-डेट है', 'سب کچھ اپ ٹو ڈیٹ ہے'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    hasDue
                        ? l10n.tr('Tap to review upcoming payments & alerts', 'आगामी बकाया व रिमाइंडर देखें', 'آنے والے بقایا اور یاد دہانیاں دیکھیں')
                        : l10n.tr('Ledger & encrypted backup look healthy', 'आपकी बही और रिमाइंडर सुरक्षित हैं', 'آپ کا کھاتہ اور بیک اپ محفوظ ہے'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: semantic.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Warm spotlight card modeled after Image 1's coral promo banner — links directly to Wedding Budget & Kharch Planner.
class WeddingPlannerSpotlightCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final VoidCallback onOpenBudget;

  const WeddingPlannerSpotlightCard({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.onOpenBudget,
  });

  @override
  Widget build(BuildContext context) {
    final endColor = Color.lerp(semantic.warning, semantic.primary, 0.45) ?? semantic.warning;
    return ExpressSquish(
      scale: 0.98,
      onTap: onOpenBudget,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [semantic.warning, endColor],
          ),
          borderRadius: BorderRadius.circular(20),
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.budgetPlannerTitle,
                    style: TextStyle(
                      color: semantic.onVibrant,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.tr(
                      'Track Tent, Invitation, Transport advances & dues cleanly.',
                      'टेंट, निमंत्रण, गाड़ी व शादी के पूरे खर्च और एडवांस संभालें।',
                      'ٹینٹ، دعوت نامہ، ٹرانسپورٹ اور شادی کے تمام اخراجات سنبھالیں۔',
                    ),
                    style: TextStyle(
                      color: semantic.onVibrant.withValues(alpha: 0.9),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: semantic.cardBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.tr('Open Planner', 'प्लानर खोलें', 'پلانر کھولیں'),
                          style: TextStyle(
                            color: semantic.warning,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded, size: 16, color: semantic.warning),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: semantic.onVibrant.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: semantic.onVibrant.withValues(alpha: 0.25),
                ),
              ),
              child: Icon(
                Icons.account_balance_wallet_rounded,
                size: 32,
                color: semantic.onVibrant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Clean Recent Entries list card (resembles Image 1's `Recent Sales` rows).
class ModernRecentEntriesCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final AsyncValue<List<TransactionEntry>> entriesAsync;
  final VoidCallback? onViewAllEntries;
  final ValueChanged<String>? onOpenEntryDetails;
  final VoidCallback onNewEntry;

  const ModernRecentEntriesCard({
    super.key,
    required this.semantic,
    required this.l10n,
    required this.entriesAsync,
    this.onViewAllEntries,
    this.onOpenEntryDetails,
    required this.onNewEntry,
  });

  @override
  Widget build(BuildContext context) {
    final localeCode = l10n.locale.languageCode;
    final entries = entriesAsync.value ?? const <TransactionEntry>[];
    final recent = entries
        .where((e) => e.status == TransactionStatus.recorded && e.archivedAt == null)
        .take(4)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.recentTransactions,
                style: TextStyle(
                  color: semantic.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (onViewAllEntries != null)
              ExpressSquish(
                scale: 0.94,
                onTap: onViewAllEntries,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Text(
                    l10n.viewShort,
                    style: TextStyle(
                      color: semantic.primary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (recent.isEmpty)
          ExpressSquish(
            scale: 0.98,
            onTap: onNewEntry,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 28,
                    color: semantic.textSecondary.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.noEntriesYet,
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...recent.map((entry) {
            final isMila = entry.direction == TransactionDirection.received ||
                entry.direction == TransactionDirection.mila;
            final dirColor = isMila ? semantic.mila : semantic.diya;
            final dirBg = isMila ? semantic.milaContainer : semantic.diyaContainer;
            final title = entry.personName ?? l10n.unknownPerson;
            final dateText = AppDateUtils.formatRelativeDate(entry.transactionDate, localeCode);
            final amountText = entry.cashAmountPaise > 0
                ? CurrencyUtils.formatPaise(entry.cashAmountPaise)
                : '${entry.items.length} ${l10n.itemsCountSuffix}';
            final typeBadge = isMila ? l10n.received : l10n.given;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExpressSquish(
                scale: 0.985,
                onTap: () => onOpenEntryDetails?.call(entry.id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: semantic.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: semantic.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: dirBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          isMila ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
                          size: 19,
                          color: dirColor,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: semantic.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              dateText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: semantic.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            amountText,
                            style: TextStyle(
                              color: semantic.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            typeBadge,
                            style: TextStyle(
                              color: dirColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }
}
