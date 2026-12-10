import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import '../../../app/app_providers.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/express_type.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../../shared/widgets/express_shapes.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../../shared/widgets/vyavahaar_loading.dart';
import '../../budget/presentation/budget_providers.dart';
import 'archive_providers.dart';

enum ArchiveFilterKind {
  all,
  entry,
  event,
  person,
  family,
  budget,
  reminder,
}

enum _ArchiveEntityKind {
  entry,
  event,
  person,
  family,
  budgetExpense,
  borrowedFund,
  reminder,
}

class _ArchiveRecord {
  final String keyId;
  final String rawId;
  final _ArchiveEntityKind kind;
  final ArchiveFilterKind filterKind;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final String? amountText;
  final DateTime? archivedAt;
  final TransactionEntry? entry;

  const _ArchiveRecord({
    required this.keyId,
    required this.rawId,
    required this.kind,
    required this.filterKind,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    this.amountText,
    this.archivedAt,
    this.entry,
  });
}

/// Unified Archive & Data Recovery Hub inside More.
/// Lets the user inspect, search, multi-select, recover, or permanently remove
/// soft-deleted Entries, Events, Relatives, Families, Budget items, and Reminders.
class ArchiveHubScreen extends ConsumerStatefulWidget {
  const ArchiveHubScreen({super.key});

  @override
  ConsumerState<ArchiveHubScreen> createState() => _ArchiveHubScreenState();
}

class _ArchiveHubScreenState extends ConsumerState<ArchiveHubScreen> {
  ArchiveFilterKind _activeFilter = ArchiveFilterKind.all;
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  bool _multiSelect = false;
  final Set<String> _selectedKeys = {};

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _invalidateAllArchiveAndActiveProviders() {
    ref.invalidate(archivedEntriesProvider);
    ref.invalidate(archivedEventsListProvider);
    ref.invalidate(archivedPeopleListProvider);
    ref.invalidate(archivedFamiliesProvider);
    ref.invalidate(archivedBudgetExpensesProvider);
    ref.invalidate(archivedArrangementsProvider);
    ref.invalidate(archivedRemindersProvider);
    ref.invalidate(entriesListProvider(null));
    ref.invalidate(activeEventsListProvider);
    ref.invalidate(activePeopleListProvider);
    ref.invalidate(activeFamiliesListProvider);
    ref.invalidate(budgetDashboardProvider);
    ref.invalidate(pendingRemindersCountProvider);
    ref.invalidate(dashboardSummaryProvider);
  }

  List<_ArchiveRecord> _collectRecords(AppLocalizations l10n) {
    final entries = ref.watch(archivedEntriesProvider).asData?.value ?? const [];
    final events = ref.watch(archivedEventsListProvider).asData?.value ?? const [];
    final people = ref.watch(archivedPeopleListProvider).asData?.value ?? const [];
    final families = ref.watch(archivedFamiliesProvider).asData?.value ?? const [];
    final expenses = ref.watch(archivedBudgetExpensesProvider).asData?.value ?? const [];
    final arrangements = ref.watch(archivedArrangementsProvider).asData?.value ?? const [];
    final reminders = ref.watch(archivedRemindersProvider).asData?.value ?? const [];

    final localeCode = l10n.locale.languageCode;
    final list = <_ArchiveRecord>[];

    for (final e in entries) {
      final isRec = e.direction.isReceived;
      final amt = e.amountPaise != null
          ? CurrencyUtils.formatPaise(e.amountPaise!)
          : l10n.itemOnly;
      list.add(
        _ArchiveRecord(
          keyId: 'entry:${e.id}',
          rawId: e.id,
          kind: _ArchiveEntityKind.entry,
          filterKind: ArchiveFilterKind.entry,
          title: e.personName ?? l10n.relativeDefault,
          subtitle: [
            AppDateUtils.formatIsoDate(e.transactionDate, localeCode),
            if (e.eventTitle != null && e.eventTitle!.isNotEmpty) e.eventTitle!,
          ].join(' • '),
          badgeLabel: isRec ? l10n.received : l10n.given,
          amountText: amt,
          archivedAt: e.archivedAt ?? e.updatedAt,
          entry: e,
        ),
      );
    }

    for (final ev in events) {
      list.add(
        _ArchiveRecord(
          keyId: 'event:${ev.id}',
          rawId: ev.id,
          kind: _ArchiveEntityKind.event,
          filterKind: ArchiveFilterKind.event,
          title: ev.title,
          subtitle: [
            AppDateUtils.formatIsoDate(ev.eventDate, localeCode),
            if (ev.venue != null && ev.venue!.isNotEmpty) ev.venue!,
          ].join(' • '),
          badgeLabel: l10n.eventTypeLabel(ev.eventType, customCategory: ev.category),
          archivedAt: ev.archivedAt ?? ev.updatedAt,
        ),
      );
    }

    for (final p in people) {
      list.add(
        _ArchiveRecord(
          keyId: 'person:${p.id}',
          rawId: p.id,
          kind: _ArchiveEntityKind.person,
          filterKind: ArchiveFilterKind.person,
          title: p.displayName,
          subtitle: [
            if (p.relationshipLabel != null && p.relationshipLabel!.isNotEmpty)
              p.relationshipLabel!,
            if (p.primaryOrAnyPhone != null) p.primaryOrAnyPhone!,
            if (p.fullAddress.isNotEmpty) p.fullAddress,
          ].join(' • '),
          badgeLabel: l10n.tabPeople,
          archivedAt: p.archivedAt ?? p.updatedAt,
        ),
      );
    }

    for (final f in families) {
      list.add(
        _ArchiveRecord(
          keyId: 'family:${f.id}',
          rawId: f.id,
          kind: _ArchiveEntityKind.family,
          filterKind: ArchiveFilterKind.family,
          title: f.name,
          subtitle: f.description ?? f.notes ?? '',
          badgeLabel: l10n.familiesTitle,
          archivedAt: f.archivedAt ?? f.updatedAt,
        ),
      );
    }

    for (final ex in expenses) {
      final item = ex.expense;
      list.add(
        _ArchiveRecord(
          keyId: 'expense:${item.id}',
          rawId: item.id,
          kind: _ArchiveEntityKind.budgetExpense,
          filterKind: ArchiveFilterKind.budget,
          title: item.title,
          subtitle: [
            item.vendorName,
            AppDateUtils.formatIsoDate(item.expenseDate, localeCode),
          ].where((s) => s.trim().isNotEmpty).join(' • '),
          badgeLabel: l10n.eventBudget,
          amountText: CurrencyUtils.formatPaise(item.paidAmountPaise),
          archivedAt: ex.archivedAt ?? item.updatedAt,
        ),
      );
    }

    for (final arr in arrangements) {
      final item = arr.arrangement;
      list.add(
        _ArchiveRecord(
          keyId: 'borrow:${item.id}',
          rawId: item.id,
          kind: _ArchiveEntityKind.borrowedFund,
          filterKind: ArchiveFilterKind.budget,
          title: item.lenderName,
          subtitle: AppDateUtils.formatIsoDate(item.takenDate, localeCode),
          badgeLabel: l10n.budgetShortTakenLabel,
          amountText: CurrencyUtils.formatPaise(item.principalPaise),
          archivedAt: arr.archivedAt ?? item.updatedAt,
        ),
      );
    }

    for (final rem in reminders) {
      final r = rem.row;
      list.add(
        _ArchiveRecord(
          keyId: 'reminder:${r.id}',
          rawId: r.id,
          kind: _ArchiveEntityKind.reminder,
          filterKind: ArchiveFilterKind.reminder,
          title: r.title,
          subtitle: [
            AppDateUtils.formatIsoDate(r.reminderDate, localeCode),
            if (r.notes != null && r.notes!.isNotEmpty) r.notes!,
          ].join(' • '),
          badgeLabel: l10n.remindersTitle,
          archivedAt: rem.archivedAt ?? DateTime.tryParse(r.updatedAt),
        ),
      );
    }

    list.sort((a, b) {
      final ta = a.archivedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.archivedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return tb.compareTo(ta);
    });
    return list;
  }

  Future<void> _restoreSingle(_ArchiveRecord rec, {bool promptDependencies = true}) async {
    final l10n = context.l10n;
    switch (rec.kind) {
      case _ArchiveEntityKind.entry:
        bool restorePerson = false;
        bool restoreEvent = false;
        final e = rec.entry;
        if (promptDependencies && e != null) {
          final linkedPerson = await ref.read(peopleRepositoryProvider).getPersonById(e.personId);
          final linkedEvent = (e.eventId != null && e.eventId!.isNotEmpty)
              ? await ref.read(eventsRepositoryProvider).getEventById(e.eventId!)
              : null;
          final needPerson = linkedPerson != null && linkedPerson.isArchived;
          final needEvent = linkedEvent != null && linkedEvent.isArchived;
          if ((needPerson || needEvent) && mounted) {
            final res = await showDialog<String>(
              context: context,
              builder: (ctx) => AlertDialog(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: Text(l10n.tr('Recover Linked Data?', 'जुड़ा डेटा भी रिकवर करें?', 'متعلقہ ریکارڈ بحال کریں؟')),
                content: Text(
                  [
                    if (needPerson) linkedPerson.fullName,
                    if (needEvent) linkedEvent.title,
                  ].join(' • '),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, 'only'),
                    child: Text(l10n.tr('Entry Only', 'केवल प्रविष्टि', 'صرف اندراج')),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(ctx, 'all'),
                    child: Text(l10n.tr('Recover All', 'साथ रिकवर करें', 'سب بحال کریں')),
                  ),
                ],
              ),
            );
            if (res == null) return;
            if (res == 'all') {
              restorePerson = needPerson;
              restoreEvent = needEvent;
            }
          }
        }
        await ref.read(entriesRepositoryProvider).restoreEntry(
              rec.rawId,
              restoreLinkedPerson: restorePerson,
              restoreLinkedEvent: restoreEvent,
            );
        break;
      case _ArchiveEntityKind.event:
        await ref.read(eventsRepositoryProvider).restoreEvent(rec.rawId);
        break;
      case _ArchiveEntityKind.person:
        await ref.read(peopleRepositoryProvider).restorePerson(rec.rawId);
        break;
      case _ArchiveEntityKind.family:
        await ref.read(familiesRepositoryProvider).restoreFamily(rec.rawId);
        break;
      case _ArchiveEntityKind.budgetExpense:
        await ref.read(budgetRepositoryProvider).restoreExpense(rec.rawId);
        break;
      case _ArchiveEntityKind.borrowedFund:
        await ref.read(budgetRepositoryProvider).restoreFundArrangement(rec.rawId);
        break;
      case _ArchiveEntityKind.reminder:
        await ref.read(databaseProvider).remindersDao.restoreReminder(rec.rawId);
        break;
    }
    _invalidateAllArchiveAndActiveProviders();
    if (mounted && promptDependencies) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tr('Recovered', 'रिकवर किया गया', 'بحال ہو گیا')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deleteForeverRecord(_ArchiveRecord rec) async {
    switch (rec.kind) {
      case _ArchiveEntityKind.entry:
        await ref.read(entriesRepositoryProvider).permanentlyDeleteEntry(rec.rawId);
        break;
      case _ArchiveEntityKind.event:
        await ref.read(eventsRepositoryProvider).deleteEventSafely(rec.rawId);
        break;
      case _ArchiveEntityKind.person:
        await ref.read(peopleRepositoryProvider).deletePersonSafely(rec.rawId);
        break;
      case _ArchiveEntityKind.family:
        await ref.read(familiesRepositoryProvider).permanentlyDeleteFamily(rec.rawId);
        break;
      case _ArchiveEntityKind.budgetExpense:
        await ref.read(budgetRepositoryProvider).permanentlyDeleteExpense(rec.rawId);
        break;
      case _ArchiveEntityKind.borrowedFund:
        await ref.read(budgetRepositoryProvider).permanentlyDeleteFundArrangement(rec.rawId);
        break;
      case _ArchiveEntityKind.reminder:
        await ref.read(databaseProvider).remindersDao.permanentlyDeleteReminder(rec.rawId);
        break;
    }
  }

  Future<void> _confirmPermanentDelete(List<_ArchiveRecord> targets) async {
    if (targets.isEmpty) return;
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.tr('Delete Forever?', 'स्थायी हटाएं?', 'مستقل حذف کریں؟')),
        content: Text(
          l10n.tr(
            '${targets.length} item(s)',
            '${targets.length} आइटम',
            '${targets.length} آئٹمز',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.diya,
              foregroundColor: semantic.onVibrant,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    for (final rec in targets) {
      await _deleteForeverRecord(rec);
    }
    _invalidateAllArchiveAndActiveProviders();
    if (mounted) {
      setState(() {
        _multiSelect = false;
        _selectedKeys.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tr('Deleted', 'स्थायी रूप से हटाया गया', 'حذف ہو گیا')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _restoreMany(List<_ArchiveRecord> targets) async {
    if (targets.isEmpty) return;
    final l10n = context.l10n;
    for (final rec in targets) {
      await _restoreSingle(rec, promptDependencies: false);
    }
    if (mounted) {
      setState(() {
        _multiSelect = false;
        _selectedKeys.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.tr('${targets.length} recovered', '${targets.length} रिकवर किए गए', '${targets.length} بحال ہو گئے')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  (IconData, Color, Color) _styleForRecord(_ArchiveRecord rec, AppSemanticColors semantic) {
    switch (rec.kind) {
      case _ArchiveEntityKind.entry:
        final isRec = rec.entry?.direction.isReceived ?? false;
        return (
          isRec ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
          isRec ? semantic.mila : semantic.diya,
          isRec ? semantic.milaContainer : semantic.diyaContainer,
        );
      case _ArchiveEntityKind.event:
        return (Icons.event_rounded, semantic.primary, semantic.primary.withValues(alpha: 0.14));
      case _ArchiveEntityKind.person:
        return (Icons.person_outline_rounded, semantic.info, semantic.infoContainer);
      case _ArchiveEntityKind.family:
        return (Icons.family_restroom_rounded, semantic.secondary, semantic.secondary.withValues(alpha: 0.14));
      case _ArchiveEntityKind.budgetExpense:
      case _ArchiveEntityKind.borrowedFund:
        return (Icons.account_balance_wallet_outlined, semantic.warning, semantic.warningContainer);
      case _ArchiveEntityKind.reminder:
        return (Icons.notifications_outlined, semantic.diya, semantic.diyaContainer);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final allRecords = _collectRecords(l10n);

    final counts = <ArchiveFilterKind, int>{
      ArchiveFilterKind.all: allRecords.length,
      for (final kind in ArchiveFilterKind.values.where((k) => k != ArchiveFilterKind.all))
        kind: allRecords.where((r) => r.filterKind == kind).length,
    };

    final filtered = allRecords.where((rec) {
      if (_activeFilter != ArchiveFilterKind.all && rec.filterKind != _activeFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        return rec.title.toLowerCase().contains(q) ||
            rec.subtitle.toLowerCase().contains(q) ||
            rec.badgeLabel.toLowerCase().contains(q) ||
            (rec.amountText?.toLowerCase().contains(q) ?? false);
      }
      return true;
    }).toList();

    final filterItems = <(ArchiveFilterKind, String)>[
      (ArchiveFilterKind.all, l10n.all),
      (ArchiveFilterKind.entry, l10n.tabBahi),
      (ArchiveFilterKind.event, l10n.tabEvents),
      (ArchiveFilterKind.person, l10n.tabPeople),
      (ArchiveFilterKind.family, l10n.familiesTitle),
      (ArchiveFilterKind.budget, l10n.eventBudget),
      (ArchiveFilterKind.reminder, l10n.remindersTitle),
    ];

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: semantic.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          _multiSelect
              ? '${_selectedKeys.length} ${l10n.selectedCount}'
              : l10n.tr('Archive', 'आर्काइव', 'آرکائیو'),
          style: TextStyle(
            color: semantic.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        leading: _multiSelect
            ? IconButton(
                icon: Icon(Icons.close_rounded, color: semantic.textPrimary),
                onPressed: () => setState(() {
                  _multiSelect = false;
                  _selectedKeys.clear();
                }),
              )
            : null,
        actions: _multiSelect
            ? [
                IconButton(
                  tooltip: l10n.tr('Recover Selected', 'चयनित रिकवर करें', 'منتخب بحال کریں'),
                  icon: Icon(Icons.restore_rounded, color: semantic.mila),
                  onPressed: _selectedKeys.isEmpty
                      ? null
                      : () => _restoreMany(
                            allRecords.where((r) => _selectedKeys.contains(r.keyId)).toList(),
                          ),
                ),
                IconButton(
                  tooltip: l10n.delete,
                  icon: Icon(Icons.delete_forever_outlined, color: semantic.diya),
                  onPressed: _selectedKeys.isEmpty
                      ? null
                      : () => _confirmPermanentDelete(
                            allRecords.where((r) => _selectedKeys.contains(r.keyId)).toList(),
                          ),
                ),
              ]
            : [
                if (allRecords.isNotEmpty)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert_rounded, color: semantic.textPrimary),
                    onSelected: (val) {
                      if (val == 'select') {
                        setState(() => _multiSelect = true);
                      } else if (val == 'restore_all') {
                        _restoreMany(filtered);
                      } else if (val == 'clear_all') {
                        _confirmPermanentDelete(filtered);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'select',
                        child: Text(l10n.tr('Select Multiple', 'एक साथ चुनें', 'متعدد منتخب کریں')),
                      ),
                      PopupMenuItem(
                        value: 'restore_all',
                        child: Text(l10n.tr('Recover All', 'सभी रिकवर करें', 'سب بحال کریں')),
                      ),
                      PopupMenuItem(
                        value: 'clear_all',
                        child: Text(
                          l10n.tr('Empty Archive', 'आर्काइव खाली करें', 'آرکائیو خالی کریں'),
                          style: TextStyle(color: semantic.diya),
                        ),
                      ),
                    ],
                  ),
              ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 6),
            child: Container(
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                style: TextStyle(fontSize: 14, color: semantic.textPrimary),
                decoration: InputDecoration(
                  hintText: l10n.search,
                  hintStyle: TextStyle(fontSize: 13.5, color: semantic.textSecondary),
                  prefixIcon: Icon(Icons.search_rounded, size: 20, color: semantic.textSecondary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded, size: 18, color: semantic.textSecondary),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 4),
              itemCount: filterItems.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final (kind, label) = filterItems[idx];
                final count = counts[kind] ?? 0;
                final selected = _activeFilter == kind;
                return ExpressSquish(
                  scale: 0.95,
                  onTap: () => setState(() => _activeFilter = kind),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: selected ? semantic.primary : semantic.cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? semantic.primary : semantic.cardBorder,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$label ($count)',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected ? semantic.onVibrant : semantic.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: VyavahaarRefreshWrapper(
              ensureScrollable: filtered.isEmpty,
              onRefresh: () => runVyavahaarRefresh(() async {
                _invalidateAllArchiveAndActiveProviders();
                await ref.read(archivedEntriesProvider.future);
              }),
              child: VyavahaarReloadSwitcher(
                child: filtered.isEmpty
                    ? Column(
                        key: ValueKey('archive_empty_${_activeFilter.name}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExpressBlob(
                            size: 64,
                            color: semantic.cardSubtleBg,
                            shape: ExpressShape.cookie,
                            child: Icon(
                              Icons.inventory_2_outlined,
                              size: 28,
                              color: semantic.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            l10n.tr('Archive Empty', 'आर्काइव खाली है', 'آرکائیو خالی ہے'),
                            style: ExpressType.titleMedium(
                              color: semantic.textPrimary,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        key: ValueKey('archive_list_${_activeFilter.name}_${filtered.length}'),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 32),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final rec = filtered[index];
                      final (icon, tint, containerBg) = _styleForRecord(rec, semantic);
                      final isChecked = _selectedKeys.contains(rec.keyId);
                      final archivedDateStr = rec.archivedAt != null
                          ? AppDateUtils.formatIsoDate(
                              rec.archivedAt!.toIso8601String().split('T').first,
                              l10n.locale.languageCode,
                            )
                          : null;

                      return ExpressCard(
                        padding: const EdgeInsets.all(14),
                        radius: 18,
                        color: isChecked
                            ? semantic.primary.withValues(alpha: 0.08)
                            : semantic.cardBg,
                        borderColor: isChecked ? semantic.primary : semantic.cardBorder,
                        borderWidth: isChecked ? 1.8 : 1.0,
                        elevation: 0,
                        onLongPress: () {
                          setState(() {
                            _multiSelect = true;
                            _selectedKeys.add(rec.keyId);
                          });
                        },
                        onTap: _multiSelect
                            ? () {
                                setState(() {
                                  if (isChecked) {
                                    _selectedKeys.remove(rec.keyId);
                                    if (_selectedKeys.isEmpty) _multiSelect = false;
                                  } else {
                                    _selectedKeys.add(rec.keyId);
                                  }
                                });
                              }
                            : null,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (_multiSelect) ...[
                                  Checkbox(
                                    value: isChecked,
                                    activeColor: semantic.primary,
                                    onChanged: (v) {
                                      setState(() {
                                        if (v == true) {
                                          _selectedKeys.add(rec.keyId);
                                        } else {
                                          _selectedKeys.remove(rec.keyId);
                                          if (_selectedKeys.isEmpty) _multiSelect = false;
                                        }
                                      });
                                    },
                                  ),
                                ] else ...[
                                  ExpressBlob(
                                    size: 40,
                                    color: containerBg,
                                    shape: ExpressShape.clover,
                                    child: Icon(icon, size: 19, color: tint),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: containerBg,
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              rec.badgeLabel,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: tint,
                                              ),
                                            ),
                                          ),
                                          if (archivedDateStr != null) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              archivedDateStr,
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                color: semantic.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        rec.title,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: semantic.textPrimary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (rec.subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          rec.subtitle,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: semantic.textSecondary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (rec.amountText != null) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    rec.amountText!,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w900,
                                      color: tint,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            if (!_multiSelect) ...[
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _confirmPermanentDelete([rec]),
                                    icon: Icon(Icons.delete_forever_outlined, size: 16, color: semantic.diya),
                                    label: Text(
                                      l10n.tr('Delete', 'स्थायी हटाएं', 'حذف کریں'),
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: semantic.diya,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonalIcon(
                                    onPressed: () => _restoreSingle(rec),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: semantic.milaContainer,
                                      foregroundColor: semantic.mila,
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    icon: const Icon(Icons.restore_rounded, size: 16),
                                    label: Text(
                                      l10n.tr('Recover', 'रिकवर करें', 'بحال کریں'),
                                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
