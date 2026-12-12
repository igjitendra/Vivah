import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/utils/currency_utils.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../domain/entities/entities.dart';
import '../../../../domain/enums/transaction_enums.dart';
import '../../../../shared/widgets/direction_badge.dart';

/// Multi-column, theme-adaptive Bahi DataGrid Table built for PC Desktop &
/// wide displays (`>= 900dp`), supporting clickable column sorting, totals
/// summary, hover feedback, and master-detail row selection.
class DesktopBahiTable extends StatelessWidget {
  final List<TransactionEntry> entries;
  final String? selectedEntryId;
  final int sortBy;
  final ValueChanged<int> onSortByChanged;
  final ValueChanged<TransactionEntry> onSelectEntry;
  final VoidCallback? onExportCsv;

  const DesktopBahiTable({
    super.key,
    required this.entries,
    required this.selectedEntryId,
    required this.sortBy,
    required this.onSortByChanged,
    required this.onSelectEntry,
    this.onExportCsv,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final localeCode = l10n.locale.languageCode;

    int totalMilaPaise = 0;
    int totalDiyaPaise = 0;
    int totalGiftItems = 0;

    for (final e in entries) {
      if (e.status != TransactionStatus.recorded || e.archivedAt != null) {
        continue;
      }
      final cash = e.cashAmountPaise;
      if (e.direction == TransactionDirection.received ||
          e.direction == TransactionDirection.mila) {
        totalMilaPaise += cash;
      } else {
        totalDiyaPaise += cash;
      }
      totalGiftItems += e.items.length;
    }

    return Column(
      children: [
        // 1. Filtered Totals Summary Strip
        Container(
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            8,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _SummaryChip(
                        label: l10n.tr('Entries', 'प्रविष्टियाँ', 'اندراجات'),
                        value: '${entries.length}',
                        color: semantic.textPrimary,
                        bgColor: semantic.cardSubtleBg,
                      ),
                      const SizedBox(width: 8),
                      _SummaryChip(
                        label: l10n.received,
                        value: CurrencyUtils.formatPaise(totalMilaPaise),
                        color: semantic.mila,
                        bgColor: semantic.milaContainer,
                      ),
                      const SizedBox(width: 8),
                      _SummaryChip(
                        label: l10n.given,
                        value: CurrencyUtils.formatPaise(totalDiyaPaise),
                        color: semantic.diya,
                        bgColor: semantic.diyaContainer,
                      ),
                      const SizedBox(width: 8),
                      _SummaryChip(
                        label: l10n.giftsLabel,
                        value: '$totalGiftItems',
                        color: semantic.giftAccent,
                        bgColor: semantic.giftContainer,
                      ),
                    ],
                  ),
                ),
              ),
              if (onExportCsv != null) ...[
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: onExportCsv,
                  icon: const Icon(Icons.table_view_outlined, size: 16),
                  label: Text(
                    l10n.tr('Export CSV', 'CSV निर्यात', 'CSV برآمد کریں'),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ],
          ),
        ),

        // 2. Sticky Table Header + Virtualized Rows
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: semantic.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                // Header Row
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: semantic.cardSubtleBg,
                    border: Border(
                      bottom: BorderSide(color: semantic.cardBorder, width: 1),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 112,
                        child: _SortableHeader(
                          label: l10n.tr('Date', 'दिनांक', 'تاریخ'),
                          active: sortBy == 0 || sortBy == 1,
                          ascending: sortBy == 1,
                          semantic: semantic,
                          onTap: () => onSortByChanged(sortBy == 0 ? 1 : 0),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          l10n.tr('Relative / Village', 'व्यक्ति व गाँव', 'شخص اور گاؤں'),
                          style: _headerStyle(semantic),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          l10n.tabEvents,
                          style: _headerStyle(semantic),
                        ),
                      ),
                      SizedBox(
                        width: 96,
                        child: Text(
                          l10n.tr('Type', 'प्रकार', 'قسم'),
                          style: _headerStyle(semantic),
                        ),
                      ),
                      SizedBox(
                        width: 116,
                        child: _SortableHeader(
                          label: l10n.cash,
                          active: sortBy == 2 || sortBy == 3,
                          ascending: sortBy == 3,
                          alignRight: true,
                          semantic: semantic,
                          onTap: () => onSortByChanged(sortBy == 2 ? 3 : 2),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Text(
                          l10n.giftsLabel,
                          style: _headerStyle(semantic),
                        ),
                      ),
                      SizedBox(
                        width: 92,
                        child: Text(
                          l10n.tr('Status', 'स्थिति', 'حیثیت'),
                          textAlign: TextAlign.center,
                          style: _headerStyle(semantic),
                        ),
                      ),
                    ],
                  ),
                ),

                // Virtualized Table Rows
                Expanded(
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => Divider(
                      height: 1,
                      thickness: 0.7,
                      color: semantic.cardBorder.withValues(alpha: 0.7),
                    ),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      final selected = entry.id == selectedEntryId;
                      final isReceived =
                          entry.direction == TransactionDirection.received ||
                              entry.direction == TransactionDirection.mila;
                      final cash = entry.cashAmountPaise;
                      final itemSummary = entry.items.isEmpty
                          ? '—'
                          : entry.items
                              .map((it) => '${it.itemName} (${it.quantity})')
                              .join(', ');

                      return Material(
                        color: selected
                            ? semantic.primary.withValues(alpha: 0.1)
                            : (index.isOdd
                                ? semantic.cardSubtleBg.withValues(alpha: 0.45)
                                : semantic.cardBg),
                        child: InkWell(
                          onTap: () => onSelectEntry(entry),
                          hoverColor: semantic.primary.withValues(alpha: 0.06),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 112,
                                  child: Text(
                                    AppDateUtils.formatIsoDate(
                                      entry.transactionDate,
                                      localeCode,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: semantic.textSecondary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        entry.personName ?? l10n.relativeDefault,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: semantic.textPrimary,
                                        ),
                                      ),
                                      if (entry.personAddress != null &&
                                          entry.personAddress!.trim().isNotEmpty)
                                        Text(
                                          entry.personAddress!.trim(),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: semantic.textSecondary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    (entry.eventTitle != null &&
                                            entry.eventTitle!.trim().isNotEmpty)
                                        ? entry.eventTitle!.trim()
                                        : '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 96,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: DirectionBadge(
                                      direction: entry.direction,
                                      isSmall: true,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 116,
                                  child: Text(
                                    cash > 0
                                        ? CurrencyUtils.formatPaise(cash)
                                        : '—',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: cash > 0
                                          ? (isReceived
                                              ? semantic.mila
                                              : semantic.diya)
                                          : semantic.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    itemSummary,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: entry.items.isNotEmpty
                                          ? semantic.giftAccent
                                          : semantic.textSecondary,
                                      fontWeight: entry.items.isNotEmpty
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                SizedBox(
                                  width: 92,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: entry.isCompleted
                                            ? semantic.milaContainer
                                            : semantic.warningContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        entry.isCompleted
                                            ? l10n.statusRecorded
                                            : l10n.statusPlanned,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700,
                                          color: entry.isCompleted
                                              ? semantic.mila
                                              : semantic.warning,
                                        ),
                                      ),
                                    ),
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
              ],
            ),
          ),
        ),
      ],
    );
  }

  TextStyle _headerStyle(AppSemanticColors semantic) => TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w800,
        color: semantic.textSecondary,
        letterSpacing: 0.2,
      );
}

class _SortableHeader extends StatelessWidget {
  final String label;
  final bool active;
  final bool ascending;
  final bool alignRight;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _SortableHeader({
    required this.label,
    required this.active,
    required this.ascending,
    this.alignRight = false,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Row(
          mainAxisAlignment:
              alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: active ? semantic.primary : semantic.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 3),
            Icon(
              active
                  ? (ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded)
                  : Icons.unfold_more_rounded,
              size: 14,
              color: active ? semantic.primary : semantic.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bgColor;

  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
