import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_providers.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/express_type.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/entities.dart';
import '../../../shared/widgets/express_button.dart';
import '../../../shared/widgets/express_settings_kit.dart';
import '../../../shared/widgets/express_shapes.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../../shared/widgets/vyavahaar_loading.dart';
import '../../printing/data/printer_settings_notifier.dart';
import '../../printing/presentation/thermal_print_sheet.dart';
import '../../printing/services/thermal_receipt_service.dart';
import '../domain/budget_models.dart';
import '../services/budget_pdf_service.dart';
import 'budget_providers.dart';
import 'budget_sheets.dart';

/// Unified Event Budget, Vendor Payments, and Returnable Fund Hub
/// accessible under More -> Budget & Kharch Planner and Event Details.
class BudgetHubScreen extends ConsumerStatefulWidget {
  final String? initialEventId;
  final int initialTab;

  const BudgetHubScreen({
    super.key,
    this.initialEventId,
    this.initialTab = 0,
  });

  @override
  ConsumerState<BudgetHubScreen> createState() => _BudgetHubScreenState();
}

class _BudgetHubScreenState extends ConsumerState<BudgetHubScreen> {
  static const _uuid = Uuid();
  String? _selectedEventId;
  late int _activeTab;
  int _payeeFilter = 0; // 0: All, 1: Pending, 2: Settled
  int _borrowFilter = 0; // 0: All, 1: Pending, 2: Settled
  bool _exportingPdf = false;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.initialEventId;
    _activeTab = widget.initialTab.clamp(0, 3);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _exportPdf(
    BudgetDashboardSnapshot snapshot,
    BudgetOverviewStats stats,
    List<BudgetExpense> scopedExpenses,
    List<FundArrangement> scopedArrangements,
  ) async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    final l10n = context.l10n;
    try {
      final matchedEvent = _selectedEventId == null
          ? null
          : snapshot.events.where((e) => e.id == _selectedEventId).firstOrNull;
      final eventTitle = matchedEvent?.title ?? l10n.budgetAllEventsFilter;
      final file = await BudgetPdfService.generateBudgetPdf(
        eventTitle: eventTitle,
        stats: stats,
        expenses: scopedExpenses,
        arrangements: scopedArrangements,
        l10n: l10n,
      );
      await BudgetPdfService.printOrSharePdf(file);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.errorGeneric}: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exportingPdf = false);
    }
  }

  Future<void> _showEditCategoryBudgetDialog(
    EventBudgetCategory cat,
  ) async {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final nameCtrl = TextEditingController(text: cat.categoryName);
    final budgetCtrl = TextEditingController(
      text: cat.estimatedAmountPaise > 0
          ? (cat.estimatedAmountPaise / 100).round().toString()
          : '',
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: semantic.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          l10n.editBudgetCategoryLabel,
          style: ExpressType.titleMedium(color: semantic.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(labelText: l10n.budgetTabCategories),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: budgetCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.plannedBudgetLabel,
                prefixText: '₹ ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              final cleanName = nameCtrl.text.trim();
              if (cleanName.isEmpty) return;
              final est =
                  CurrencyUtils.parseInputToPaise(budgetCtrl.text.trim()) ?? 0;
              await ref.read(eventsRepositoryProvider).updateBudgetCategory(
                    cat.copyWith(
                      categoryName: cleanName,
                      estimatedAmountPaise: est,
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.primary,
              foregroundColor: semantic.onVibrant,
            ),
            child: Text(l10n.save),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    budgetCtrl.dispose();
  }

  Future<void> _showCreateSingleCategoryDialog(List<Event> events) async {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    if (events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.createEventBeforeExpenseHint)),
      );
      return;
    }

    var eventId = _selectedEventId ?? events.first.id;
    final nameCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (dlgCtx, setDlgState) => AlertDialog(
          backgroundColor: semantic.cardBg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Text(
            l10n.addNewCategoryBtn,
            style: ExpressType.titleMedium(color: semantic.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: eventId,
                isExpanded: true,
                decoration: InputDecoration(labelText: l10n.tabEvents),
                items: events
                    .map((e) => DropdownMenuItem(
                          value: e.id,
                          child: Text(e.title, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlgState(() => eventId = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: InputDecoration(labelText: l10n.budgetTabCategories),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: budgetCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.plannedBudgetLabel,
                  prefixText: '₹ ',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dlgCtx),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () async {
                final cleanName = nameCtrl.text.trim();
                if (cleanName.isEmpty) return;
                final est =
                    CurrencyUtils.parseInputToPaise(budgetCtrl.text.trim()) ?? 0;
                await ref.read(eventsRepositoryProvider).addBudgetCategory(
                      EventBudgetCategory(
                        id: _uuid.v4(),
                        eventId: eventId,
                        categoryName: cleanName,
                        estimatedAmountPaise: est,
                        actualAmountPaise: 0,
                        createdAt: DateTime.now(),
                      ),
                    );
                if (dlgCtx.mounted) Navigator.pop(dlgCtx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: semantic.primary,
                foregroundColor: semantic.onVibrant,
              ),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    budgetCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final snapAsync = ref.watch(budgetDashboardProvider);

    return snapAsync.when(
      loading: () => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(title: Text(l10n.budgetPlannerTitle)),
        body: const VyavahaarSkeletonList(showSummaryStrip: true),
      ),
      error: (err, _) => Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(title: Text(l10n.budgetPlannerTitle)),
        body: Center(child: Text('${l10n.errorGeneric}: $err')),
      ),
      data: (snapshot) {
        if (_selectedEventId != null &&
            !snapshot.events.any((e) => e.id == _selectedEventId)) {
          _selectedEventId = null;
        }

        final scopedCategories = _selectedEventId == null
            ? snapshot.categories
            : snapshot.categories
                .where((c) => c.eventId == _selectedEventId)
                .toList();
        final scopedExpenses = _selectedEventId == null
            ? snapshot.expenses
            : snapshot.expenses
                .where((e) => e.eventId == _selectedEventId)
                .toList();
        final scopedArrangements = _selectedEventId == null
            ? snapshot.arrangements
            : snapshot.arrangements
                .where((a) => a.eventId == _selectedEventId)
                .toList();

        final stats = BudgetCalculations.summarize(
          categories: snapshot.categories,
          expenses: snapshot.expenses,
          arrangements: snapshot.arrangements,
          eventId: _selectedEventId,
        );

        final eventNamesById = {
          for (final e in snapshot.events) e.id: e.title,
        };
        final selectedEventTitle = _selectedEventId == null
            ? l10n.budgetAllEventsFilter
            : eventNamesById[_selectedEventId!];

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 58,
            leadingWidth: 66,
            shape: const Border(),
            leading: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Center(
                child: ExpressIconButton(
                  icon: Icons.arrow_back_rounded,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: ExpressIconButton(
                    icon: Icons.print_outlined,
                    tooltip: l10n.printReceiptBtn,
                    onPressed: () {
                      final family = ref.read(familyProfileProvider).value ??
                          const FamilyProfile();
                      final config = ref.read(printerSettingsProvider);
                      final receipt =
                          ThermalReceiptService.buildEventSummaryReceipt(
                        eventTitle:
                            selectedEventTitle ?? l10n.budgetAllEventsFilter,
                        stats: stats,
                        family: family,
                        config: config,
                        l10n: l10n,
                      );
                      ThermalPrintSheet.show(context, receipt: receipt);
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: _exportingPdf
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: semantic.primary,
                          ),
                        )
                      : ExpressIconButton(
                          icon: Icons.picture_as_pdf_outlined,
                          tooltip: 'PDF',
                          onPressed: () => _exportPdf(
                            snapshot,
                            stats,
                            scopedExpenses,
                            scopedArrangements,
                          ),
                        ),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              VyavahaarRefreshWrapper(
                onRefresh: () => runVyavahaarRefresh(() async {
                  ref.invalidate(budgetDashboardProvider);
                  await ref.read(budgetDashboardProvider.future);
                }),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(
                      18,
                      2,
                      18,
                      AppSpacing.floatingTabBottomPadding + 56,
                    ),
                    children: [
                      ExpressHeadline(
                        title: l10n.budgetPlannerTitle,
                        subtitle: l10n.budgetPlannerSubtitle,
                      ),
                      const SizedBox(height: 14),

                      // Event Filter Pills
                      _EventFilterStrip(
                        events: snapshot.events,
                        selectedEventId: _selectedEventId,
                        onSelected: (id) => setState(() => _selectedEventId = id),
                      ),
                      const SizedBox(height: 14),

                      // Hero Summary Card
                      _BudgetHeroSummaryCard(
                        stats: stats,
                        scopeLabel: selectedEventTitle ?? l10n.budgetAllEventsFilter,
                        onSetupBudget: snapshot.events.isNotEmpty
                            ? () => showAddCategoryPresetsSheet(
                                  context: context,
                                  ref: ref,
                                  events: snapshot.events,
                                  preselectedEventId: _selectedEventId,
                                )
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // 4-Tab Segmented Switcher
                      _BudgetTabBar(
                        activeTab: _activeTab,
                        onTabChanged: (t) => setState(() => _activeTab = t),
                      ),
                      const SizedBox(height: 12),

                      // Compact Search Box across Vendors, Categories, Expenses & Borrowed
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (v) =>
                            setState(() => _searchQuery = v.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: l10n.budgetSearchHint,
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 19,
                            color: semantic.textSecondary,
                          ),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                ),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (_activeTab == 0)
                        _OverviewTab(
                          stats: stats,
                          categories: scopedCategories,
                          expenses: _searchQuery.isEmpty
                              ? scopedExpenses
                              : scopedExpenses
                                  .where((e) =>
                                      e.vendorName.toLowerCase().contains(_searchQuery) ||
                                      e.title.toLowerCase().contains(_searchQuery) ||
                                      e.categoryName.toLowerCase().contains(_searchQuery) ||
                                      (e.notes?.toLowerCase().contains(_searchQuery) ?? false))
                                  .toList(),
                          events: snapshot.events,
                          selectedEventId: _selectedEventId,
                          onSwitchTab: (t) => setState(() => _activeTab = t),
                          onAddPresets: () => showAddCategoryPresetsSheet(
                            context: context,
                            ref: ref,
                            events: snapshot.events,
                            preselectedEventId: _selectedEventId,
                          ),
                          onAddExpense: () => showAddBudgetExpenseSheet(
                            context: context,
                            ref: ref,
                            events: snapshot.events,
                            allCategories: snapshot.categories,
                            preselectedEventId: _selectedEventId,
                          ),
                          onTapExpense: (exp) => showExpenseDetailSheet(
                            context: context,
                            ref: ref,
                            expense: exp,
                          ),
                          onAddBorrow: () => showAddFundArrangementSheet(
                            context: context,
                            ref: ref,
                            events: snapshot.events,
                            preselectedEventId: _selectedEventId,
                          ),
                        )
                      else if (_activeTab == 1)
                        _CategoriesTab(
                          categories: _searchQuery.isEmpty
                              ? scopedCategories
                              : scopedCategories.where((c) {
                                  if (c.categoryName.toLowerCase().contains(_searchQuery)) {
                                    return true;
                                  }
                                  return scopedExpenses.any((e) =>
                                      e.categoryId == c.id &&
                                      (e.vendorName.toLowerCase().contains(_searchQuery) ||
                                          e.title.toLowerCase().contains(_searchQuery)));
                                }).toList(),
                          expenses: _searchQuery.isEmpty
                              ? scopedExpenses
                              : scopedExpenses
                                  .where((e) =>
                                      e.vendorName.toLowerCase().contains(_searchQuery) ||
                                      e.title.toLowerCase().contains(_searchQuery) ||
                                      e.categoryName.toLowerCase().contains(_searchQuery))
                                  .toList(),
                          events: snapshot.events,
                          eventNamesById: eventNamesById,
                          selectedEventId: _selectedEventId,
                          onAddPresets: () => showAddCategoryPresetsSheet(
                            context: context,
                            ref: ref,
                            events: snapshot.events,
                            preselectedEventId: _selectedEventId,
                          ),
                          onAddCustomCategory: () =>
                              _showCreateSingleCategoryDialog(snapshot.events),
                          onQuickTransport: () {
                            final transportCat = scopedCategories.where((c) {
                              final lower = c.categoryName.toLowerCase();
                              return lower.contains('वाहन') ||
                                  lower.contains('यात्रा') ||
                                  lower.contains('transport') ||
                                  lower.contains('travel') ||
                                  lower.contains('vehicles') ||
                                  lower.contains('سفر');
                            }).firstOrNull;
                            showAddBudgetExpenseSheet(
                              context: context,
                              ref: ref,
                              events: snapshot.events,
                              allCategories: snapshot.categories,
                              preselectedEventId:
                                  transportCat?.eventId ?? _selectedEventId,
                              preselectedCategoryId: transportCat?.id,
                              prefillTitle: transportCat == null ? 'Transport' : null,
                            );
                          },
                          onEditCategory: _showEditCategoryBudgetDialog,
                          onAddExpenseForCategory: (cat) =>
                              showAddBudgetExpenseSheet(
                            context: context,
                            ref: ref,
                            events: snapshot.events,
                            allCategories: snapshot.categories,
                            preselectedEventId: cat.eventId,
                            preselectedCategoryId: cat.id,
                          ),
                          onTapExpense: (exp) => showExpenseDetailSheet(
                            context: context,
                            ref: ref,
                            expense: exp,
                          ),
                        )
                      else if (_activeTab == 2)
                        _PayeesTab(
                          vendorSummaries: _searchQuery.isEmpty
                              ? stats.vendorSummaries
                              : stats.vendorSummaries.where((v) {
                                  if (v.vendorName.toLowerCase().contains(_searchQuery) ||
                                      (v.vendorPhone?.toLowerCase().contains(_searchQuery) ?? false)) {
                                    return true;
                                  }
                                  return v.expenses.any((e) =>
                                      e.title.toLowerCase().contains(_searchQuery) ||
                                      e.categoryName.toLowerCase().contains(_searchQuery));
                                }).toList(),
                          filterMode: _payeeFilter,
                          onFilterChanged: (f) => setState(() => _payeeFilter = f),
                          onAddInstallment: (exp) => showAddInstallmentSheet(
                            context: context,
                            ref: ref,
                            expense: exp,
                          ),
                          onTapExpense: (exp) => showExpenseDetailSheet(
                            context: context,
                            ref: ref,
                            expense: exp,
                          ),
                          onAddNewForVendor: (v) => showAddBudgetExpenseSheet(
                            context: context,
                            ref: ref,
                            events: snapshot.events,
                            allCategories: snapshot.categories,
                            preselectedEventId: _selectedEventId,
                            prefillVendorName: v.vendorName,
                            prefillVendorPhone: v.vendorPhone,
                          ),
                        )
                      else
                        _BorrowedFundsTab(
                          stats: stats,
                          arrangements: _searchQuery.isEmpty
                              ? scopedArrangements
                              : scopedArrangements
                                  .where((a) =>
                                      a.lenderName.toLowerCase().contains(_searchQuery) ||
                                      (a.notes?.toLowerCase().contains(_searchQuery) ?? false))
                                  .toList(),
                          eventNamesById: eventNamesById,
                          filterMode: _borrowFilter,
                          onFilterChanged: (f) => setState(() => _borrowFilter = f),
                          onRecordReturn: (arr) => showRecordRepaymentSheet(
                            context: context,
                            ref: ref,
                            arrangement: arr,
                          ),
                          onTapArrangement: (arr) => showArrangementDetailSheet(
                            context: context,
                            ref: ref,
                            arrangement: arr,
                            eventName: arr.eventId != null
                                ? eventNamesById[arr.eventId!]
                                : null,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              ),

              // Floating Split Pill Quick-Entry Dock
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: phoneWidth),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: semantic.cardBg,
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: semantic.cardBorder),
                          boxShadow: [
                            BoxShadow(
                              color: semantic.shadow,
                              blurRadius: 18,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: ExpressButton(
                                label: l10n.addExpenseBtn,
                                icon: Icons.receipt_long_rounded,
                                compact: true,
                                expand: true,
                                onPressed: () => showAddBudgetExpenseSheet(
                                  context: context,
                                  ref: ref,
                                  events: snapshot.events,
                                  allCategories: snapshot.categories,
                                  preselectedEventId: _selectedEventId,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ExpressButton(
                                label: l10n.budgetShortAddBorrowBtn,
                                icon: Icons.handshake_outlined,
                                tone: ExpressTone.tonal,
                                tint: semantic.warning,
                                foregroundColor: semantic.warning,
                                compact: true,
                                expand: true,
                                onPressed: () => showAddFundArrangementSheet(
                                  context: context,
                                  ref: ref,
                                  events: snapshot.events,
                                  preselectedEventId: _selectedEventId,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EventFilterStrip extends StatelessWidget {
  final List<Event> events;
  final String? selectedEventId;
  final ValueChanged<String?> onSelected;

  const _EventFilterStrip({
    required this.events,
    required this.selectedEventId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);

    Widget buildChip({required String? id, required String label}) {
      final active = selectedEventId == id;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ExpressSquish(
          onTap: () => onSelected(id),
          child: AnimatedContainer(
            duration: Express.fast,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: active ? semantic.primary : semantic.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: active ? semantic.primary : semantic.cardBorder,
              ),
            ),
            child: Text(
              label,
              style: ExpressType.labelMedium(
                color: active ? semantic.onVibrant : semantic.textPrimary,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          buildChip(id: null, label: l10n.budgetAllEventsFilter),
          for (final e in events) buildChip(id: e.id, label: e.title),
        ],
      ),
    );
  }
}

class _BudgetHeroSummaryCard extends StatelessWidget {
  final BudgetOverviewStats stats;
  final String scopeLabel;
  final VoidCallback? onSetupBudget;

  const _BudgetHeroSummaryCard({
    required this.stats,
    required this.scopeLabel,
    this.onSetupBudget,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final pct = (stats.utilizationRatio * 100).round();
    final hasBudget = stats.plannedBudgetPaise > 0;

    return Container(
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: scope pill + planned budget + utilization badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 14,
                          color: semantic.onHeroMuted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${l10n.plannedBudgetLabel} • $scopeLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ExpressType.labelMedium(
                              color: semantic.onHeroMuted,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyUtils.formatPaise(stats.plannedBudgetPaise),
                              style: ExpressType.headlineMedium(
                                color: semantic.onHero,
                                weight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (!hasBudget && onSetupBudget != null) ...[
                          const SizedBox(width: 10),
                          ExpressSquish(
                            onTap: onSetupBudget,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.heroHighlight.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: semantic.heroHighlight.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.add_rounded,
                                    size: 14,
                                    color: semantic.heroHighlight,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    l10n.budgetSetupBtn,
                                    style: ExpressType.labelSmall(
                                      color: semantic.heroHighlight,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              // Utilization / Committed badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: stats.isOverBudget
                      ? semantic.badgeAlertBg
                      : semantic.heroHighlight.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      hasBudget
                          ? '$pct%'
                          : (stats.totalCommittedCostPaise > 0
                              ? CurrencyUtils.formatPaise(stats.totalCommittedCostPaise)
                              : '0%'),
                      style: ExpressType.titleSmall(
                        color: stats.isOverBudget
                            ? semantic.onBadgeAlert
                            : semantic.heroHighlight,
                        weight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      hasBudget || stats.totalCommittedCostPaise == 0
                          ? l10n.budgetUsedLabel
                          : l10n.budgetShortDealLabel,
                      style: ExpressType.labelSmall(
                        color: (stats.isOverBudget
                                ? semantic.onBadgeAlert
                                : semantic.heroHighlight)
                            .withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Progress bar + remaining/over caption
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: stats.utilizationRatio,
              minHeight: 8,
              backgroundColor: semantic.onHero.withValues(alpha: 0.14),
              color: stats.isOverBudget
                  ? semantic.badgeAlertBg
                  : semantic.heroHighlight,
            ),
          ),
          if (hasBudget) ...[
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${l10n.totalPaidOutLabel}: ${CurrencyUtils.formatPaise(stats.totalPaidPaise)}',
                      style: ExpressType.labelSmall(color: semantic.onHeroMuted),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      stats.isOverBudget
                          ? '${l10n.budgetOverByLabel}: ${CurrencyUtils.formatPaise(stats.overBudgetPaise)}'
                          : '${l10n.balanceRemainingLabel}: ${CurrencyUtils.formatPaise(stats.budgetRemainingPaise)}',
                      style: ExpressType.labelSmall(
                        color: stats.isOverBudget
                            ? semantic.badgeAlertBg
                            : semantic.heroHighlight,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),

          // Frosted 3-stat tray with vertical dividers
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: semantic.onHero.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _HeroStatCell(
                      icon: Icons.check_circle_outline_rounded,
                      label: l10n.totalPaidOutLabel,
                      value: CurrencyUtils.formatPaise(stats.totalPaidPaise),
                      valueColor: semantic.onHero,
                      labelColor: semantic.onHeroMuted,
                    ),
                  ),
                  _HeroStatDivider(color: semantic.onHero),
                  Expanded(
                    child: _HeroStatCell(
                      icon: Icons.storefront_outlined,
                      label: l10n.vendorPendingLabel,
                      value: CurrencyUtils.formatPaise(stats.totalVendorPendingPaise),
                      valueColor: stats.totalVendorPendingPaise > 0
                          ? semantic.heroHighlight
                          : semantic.onHero,
                      labelColor: semantic.onHeroMuted,
                    ),
                  ),
                  _HeroStatDivider(color: semantic.onHero),
                  Expanded(
                    child: _HeroStatCell(
                      icon: Icons.handshake_outlined,
                      label: l10n.returnRemainingLabel,
                      value: CurrencyUtils.formatPaise(stats.totalBorrowRemainingPaise),
                      valueColor: stats.totalBorrowRemainingPaise > 0
                          ? semantic.heroHighlight
                          : semantic.onHero,
                      labelColor: semantic.onHeroMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

class _HeroStatDivider extends StatelessWidget {
  final Color color;
  const _HeroStatDivider({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      color: color.withValues(alpha: 0.2),
    );
  }
}

class _HeroStatCell extends StatelessWidget {
  final IconData? icon;
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  const _HeroStatCell({
    this.icon,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 11, color: labelColor),
                const SizedBox(width: 3),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ExpressType.labelSmall(color: labelColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: ExpressType.titleSmall(
                color: valueColor,
                weight: FontWeight.w800,
              ).copyWith(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetTabBar extends StatelessWidget {
  final int activeTab;
  final ValueChanged<int> onTabChanged;

  const _BudgetTabBar({
    required this.activeTab,
    required this.onTabChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);

    final tabs = [
      (label: l10n.budgetTabOverview, icon: Icons.dashboard_outlined),
      (label: l10n.budgetTabCategories, icon: Icons.category_outlined),
      (label: l10n.budgetTabPayees, icon: Icons.storefront_outlined),
      (label: l10n.budgetTabBorrowed, icon: Icons.handshake_outlined),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: semantic.cardBorder),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: ExpressSquish(
                onTap: () => onTabChanged(i),
                child: AnimatedContainer(
                  duration: Express.fast,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                  decoration: BoxDecoration(
                    color: activeTab == i
                        ? semantic.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        tabs[i].icon,
                        size: 17,
                        color: activeTab == i
                            ? semantic.onVibrant
                            : semantic.textSecondary,
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          tabs[i].label,
                          maxLines: 1,
                          style: ExpressType.labelSmall(
                            color: activeTab == i
                                ? semantic.onVibrant
                                : semantic.textSecondary,
                            weight: FontWeight.w700,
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
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final BudgetOverviewStats stats;
  final List<EventBudgetCategory> categories;
  final List<BudgetExpense> expenses;
  final List<Event> events;
  final String? selectedEventId;
  final ValueChanged<int> onSwitchTab;
  final VoidCallback onAddPresets;
  final VoidCallback onAddExpense;
  final ValueChanged<BudgetExpense> onTapExpense;
  final VoidCallback onAddBorrow;

  const _OverviewTab({
    required this.stats,
    required this.categories,
    required this.expenses,
    required this.events,
    required this.selectedEventId,
    required this.onSwitchTab,
    required this.onAddPresets,
    required this.onAddExpense,
    required this.onTapExpense,
    required this.onAddBorrow,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final recentExpenses = [...expenses]
      ..sort((a, b) => b.expenseDate.compareTo(a.expenseDate));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Quick Pending Action Links
        if (stats.totalVendorPendingPaise > 0 ||
            stats.totalBorrowRemainingPaise > 0) ...[
          ExpressGroup(
            children: [
              if (stats.totalVendorPendingPaise > 0)
                ExpressTile(
                  icon: Icons.storefront_outlined,
                  tint: semantic.warning,
                  title: l10n.budgetQuickVendorDueTitle,
                  value: CurrencyUtils.formatPaise(stats.totalVendorPendingPaise),
                  onTap: () => onSwitchTab(2),
                ),
              if (stats.totalBorrowRemainingPaise > 0)
                ExpressTile(
                  icon: Icons.handshake_outlined,
                  tint: semantic.diya,
                  title: l10n.budgetQuickBorrowDueTitle,
                  subtitle: '${stats.activeArrangementsCount} ${l10n.budgetActiveCountSuffix}',
                  value: CurrencyUtils.formatPaise(stats.totalBorrowRemainingPaise),
                  onTap: () => onSwitchTab(3),
                ),
            ],
          ),
          const SizedBox(height: 16),
        ],

        // Borrowed Funds Overview Card
        Container(
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: stats.totalBorrowRemainingPaise > 0
                  ? semantic.warning.withValues(alpha: 0.4)
                  : semantic.cardBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 0),
                child: Row(
                  children: [
                    ExpressBlob(
                      size: 38,
                      color: semantic.warningContainer,
                      shape: ExpressShape.cookie,
                      child: Icon(
                        Icons.handshake_outlined,
                        size: 19,
                        color: semantic.warning,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.budgetTabBorrowed,
                        style: ExpressType.titleMedium(color: semantic.textPrimary),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onSwitchTab(3),
                      child: Text(l10n.all),
                    ),
                  ],
                ),
              ),
              if (stats.totalBorrowedPaise > 0) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: (stats.totalReturnedPaise / stats.totalBorrowedPaise)
                          .clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: semantic.cardSubtleBg,
                      color: semantic.mila,
                    ),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                child: Row(
                  children: [
                    _MiniStat(
                      label: l10n.budgetShortTakenLabel,
                      value: CurrencyUtils.formatPaise(stats.totalBorrowedPaise),
                      color: semantic.textPrimary,
                    ),
                    _MiniStat(
                      label: l10n.returnedAmountLabel,
                      value: CurrencyUtils.formatPaise(stats.totalReturnedPaise),
                      color: semantic.mila,
                    ),
                    _MiniStat(
                      label: l10n.returnRemainingLabel,
                      value: CurrencyUtils.formatPaise(stats.totalBorrowRemainingPaise),
                      color: stats.totalBorrowRemainingPaise > 0
                          ? semantic.diya
                          : semantic.mila,
                    ),
                  ],
                ),
              ),
              if (stats.totalBorrowedPaise == 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  child: ActionChip(
                    avatar: Icon(Icons.add, size: 16, color: semantic.primary),
                    label: Text(l10n.budgetShortAddBorrowBtn),
                    onPressed: onAddBorrow,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Category Breakdown Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExpressBlob(
                    size: 38,
                    color: semantic.primary.withValues(alpha: 0.1),
                    shape: ExpressShape.cookie,
                    child: Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 19,
                      color: semantic.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.budgetTabCategories,
                      style: ExpressType.titleMedium(color: semantic.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => onSwitchTab(1),
                    child: Text(l10n.all),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (categories.isEmpty) ...[
                Text(
                  l10n.noExpensesYet,
                  style: ExpressType.bodyMedium(
                    color: semantic.textPrimary,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.budgetNoExpensesHint,
                  style: ExpressType.bodySmall(color: semantic.textSecondary),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (events.isNotEmpty)
                      ActionChip(
                        avatar: Icon(
                          Icons.auto_fix_high_outlined,
                          size: 16,
                          color: semantic.primary,
                        ),
                        label: Text(l10n.addCategoryPresetsBtn),
                        onPressed: onAddPresets,
                      ),
                    ActionChip(
                      avatar: Icon(
                        Icons.add_rounded,
                        size: 17,
                        color: semantic.mila,
                      ),
                      label: Text(l10n.addExpenseBtn),
                      onPressed: onAddExpense,
                    ),
                  ],
                ),
              ] else
                ...categories.take(6).map((cat) {
                  final spent = cat.actualAmountPaise;
                  final est = cat.estimatedAmountPaise;
                  final ratio = est > 0 ? (spent / est).clamp(0.0, 1.0) : 0.0;
                  final over = est > 0 && spent > est;
                  final barColor = over
                      ? semantic.diya
                      : (ratio >= 0.85 ? semantic.warning : semantic.primary);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                cat.categoryName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ExpressType.labelLarge(
                                  color: semantic.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              est > 0
                                  ? '${CurrencyUtils.formatPaise(spent)} / ${CurrencyUtils.formatPaise(est)}'
                                  : CurrencyUtils.formatPaise(spent),
                              style: ExpressType.labelMedium(
                                color: over ? semantic.diya : semantic.textSecondary,
                                weight: over ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: semantic.cardSubtleBg,
                            color: barColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),

        if (recentExpenses.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: semantic.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.budgetRecentExpensesLabel,
                        style: ExpressType.titleMedium(color: semantic.textPrimary),
                      ),
                    ),
                    TextButton(
                      onPressed: () => onSwitchTab(2),
                      child: Text(l10n.all),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ExpressGroup(
                  children: [
                    for (final exp in recentExpenses.take(3))
                      _ExpenseListTile(
                        expense: exp,
                        onTap: () => onTapExpense(exp),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _CategoriesTab extends StatelessWidget {
  final List<EventBudgetCategory> categories;
  final List<BudgetExpense> expenses;
  final List<Event> events;
  final Map<String, String> eventNamesById;
  final String? selectedEventId;
  final VoidCallback onAddPresets;
  final VoidCallback onAddCustomCategory;
  final VoidCallback onQuickTransport;
  final ValueChanged<EventBudgetCategory> onEditCategory;
  final ValueChanged<EventBudgetCategory> onAddExpenseForCategory;
  final ValueChanged<BudgetExpense> onTapExpense;

  const _CategoriesTab({
    required this.categories,
    required this.expenses,
    required this.events,
    required this.eventNamesById,
    required this.selectedEventId,
    required this.onAddPresets,
    required this.onAddCustomCategory,
    required this.onQuickTransport,
    required this.onEditCategory,
    required this.onAddExpenseForCategory,
    required this.onTapExpense,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final categoryIds = categories.map((c) => c.id).toSet();
    final uncategorized = expenses
        .where((e) => e.categoryId == null || !categoryIds.contains(e.categoryId))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: Icon(Icons.auto_fix_high_outlined,
                  size: 16, color: semantic.primary),
              label: Text(l10n.addCategoryPresetsBtn),
              onPressed: onAddPresets,
            ),
            ActionChip(
              avatar: Icon(Icons.add_rounded, size: 17, color: semantic.mila),
              label: Text(l10n.addNewCategoryBtn),
              onPressed: onAddCustomCategory,
            ),
            ActionChip(
              avatar: Icon(Icons.local_shipping_outlined,
                  size: 16, color: semantic.info),
              label: Text(l10n.quickTransportBtn),
              onPressed: onQuickTransport,
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (categories.isEmpty && uncategorized.isEmpty)
          _EmptyStateBox(
            icon: Icons.category_outlined,
            message: l10n.noExpensesYet,
            hint: l10n.budgetNoExpensesHint,
          )
        else ...[
          for (final cat in categories) ...[
            _CategoryCard(
              category: cat,
              eventLabel: selectedEventId == null ? eventNamesById[cat.eventId] : null,
              expenses:
                  expenses.where((e) => e.categoryId == cat.id).toList(),
              onEdit: () => onEditCategory(cat),
              onAddExpense: () => onAddExpenseForCategory(cat),
              onTapExpense: onTapExpense,
            ),
            const SizedBox(height: 12),
          ],
          if (uncategorized.isNotEmpty) ...[
            ExpressSectionLabel(l10n.unlinkedGeneralLabel),
            ExpressGroup(
              children: [
                for (final exp in uncategorized)
                  _ExpenseListTile(
                    expense: exp,
                    onTap: () => onTapExpense(exp),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final EventBudgetCategory category;
  final String? eventLabel;
  final List<BudgetExpense> expenses;
  final VoidCallback onEdit;
  final VoidCallback onAddExpense;
  final ValueChanged<BudgetExpense> onTapExpense;

  const _CategoryCard({
    required this.category,
    required this.eventLabel,
    required this.expenses,
    required this.onEdit,
    required this.onAddExpense,
    required this.onTapExpense,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final est = category.estimatedAmountPaise;
    final spent = category.actualAmountPaise;
    final committed = expenses.fold<int>(
      0,
      (sum, e) => sum + e.effectiveTotalPaise,
    );
    final pending = expenses.fold<int>(
      0,
      (sum, e) => sum + e.remainingPaise,
    );
    final effectiveUsage = committed > spent ? committed : spent;
    final over = est > 0 && effectiveUsage > est;
    final ratio = est > 0 ? (effectiveUsage / est).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: over ? semantic.diyaBorder : semantic.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ExpressBlob(
                size: 36,
                color: (over ? semantic.diya : semantic.primary)
                    .withValues(alpha: 0.14),
                shape: ExpressShape.cookie,
                child: Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                  color: over ? semantic.diya : semantic.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.categoryName,
                      style: ExpressType.titleMedium(color: semantic.textPrimary),
                    ),
                    if (eventLabel != null)
                      Text(
                        eventLabel!,
                        style: ExpressType.labelSmall(
                          color: semantic.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: Icon(Icons.edit_outlined,
                    size: 18, color: semantic.textSecondary),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                onPressed: onAddExpense,
                icon: Icon(Icons.add_circle_outline_rounded,
                    size: 20, color: semantic.primary),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          if (est > 0) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 5,
                backgroundColor: semantic.cardSubtleBg,
                color: over ? semantic.diya : semantic.mila,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                '${l10n.plannedBudgetLabel}: ${CurrencyUtils.formatPaise(est)}',
                style: ExpressType.labelSmall(color: semantic.textSecondary),
              ),
              if (committed > spent)
                Text(
                  '${l10n.budgetCommittedLabel}: ${CurrencyUtils.formatPaise(committed)}',
                  style: ExpressType.labelSmall(
                    color: over ? semantic.diya : semantic.textPrimary,
                    weight: FontWeight.w700,
                  ),
                ),
              Text(
                '${l10n.totalPaidOutLabel}: ${CurrencyUtils.formatPaise(spent)}',
                style: ExpressType.labelSmall(
                  color: semantic.mila,
                  weight: FontWeight.w800,
                ),
              ),
              if (pending > 0)
                Text(
                  '${l10n.balanceRemainingLabel}: ${CurrencyUtils.formatPaise(pending)}',
                  style: ExpressType.labelSmall(
                    color: semantic.warning,
                    weight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          if (expenses.isNotEmpty) ...[
            const SizedBox(height: 10),
            ExpressGroup(
              children: [
                for (final exp in expenses)
                  _ExpenseListTile(
                    expense: exp,
                    onTap: () => onTapExpense(exp),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ExpenseListTile extends StatelessWidget {
  final BudgetExpense expense;
  final VoidCallback onTap;

  const _ExpenseListTile({
    required this.expense,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final pending = expense.remainingPaise;

    return ExpressTile(
      dense: true,
      icon: expense.paymentMode == 'upi'
          ? Icons.qr_code_2_rounded
          : Icons.payments_outlined,
      tint: pending > 0 ? semantic.warning : semantic.mila,
      title: '${expense.vendorName} • ${expense.title}',
      subtitle: [
        AppDateUtils.formatLocalizedDate(
          expense.expenseDate,
          l10n.locale.languageCode,
        ),
        if (expense.upiApp != null) expense.upiApp!,
        if (expense.billPhotoPath?.isNotEmpty ?? false) l10n.billAttachedBadge,
      ].join(' • '),
      value: pending > 0
          ? '${CurrencyUtils.formatPaise(expense.paidAmountPaise)} (${CurrencyUtils.formatPaise(pending)})'
          : CurrencyUtils.formatPaise(expense.paidAmountPaise),
      onTap: onTap,
    );
  }
}

class _PayeesTab extends StatelessWidget {
  final List<VendorBudgetSummary> vendorSummaries;
  final int filterMode;
  final ValueChanged<int> onFilterChanged;
  final ValueChanged<BudgetExpense> onAddInstallment;
  final ValueChanged<BudgetExpense> onTapExpense;
  final ValueChanged<VendorBudgetSummary> onAddNewForVendor;

  const _PayeesTab({
    required this.vendorSummaries,
    required this.filterMode,
    required this.onFilterChanged,
    required this.onAddInstallment,
    required this.onTapExpense,
    required this.onAddNewForVendor,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final filtered = switch (filterMode) {
      1 => vendorSummaries.where((v) => !v.isSettled).toList(),
      2 => vendorSummaries.where((v) => v.isSettled).toList(),
      _ => vendorSummaries,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TriFilterRow(
          selected: filterMode,
          onChanged: onFilterChanged,
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          _EmptyStateBox(
            icon: Icons.storefront_outlined,
            message: l10n.noExpensesYet,
            hint: l10n.budgetNoPayeesHint,
          )
        else
          for (final vendor in filtered) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: vendor.isSettled
                      ? semantic.cardBorder
                      : semantic.warning.withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ExpressBlob(
                        size: 40,
                        color: (vendor.isSettled ? semantic.mila : semantic.warning)
                            .withValues(alpha: 0.14),
                        shape: ExpressShape.cookie,
                        child: Text(
                          vendor.vendorName.isNotEmpty
                              ? vendor.vendorName.characters.first.toUpperCase()
                              : '?',
                          style: ExpressType.titleMedium(
                            color: vendor.isSettled
                                ? semantic.mila
                                : semantic.warning,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              vendor.vendorName,
                              style: ExpressType.titleMedium(
                                color: semantic.textPrimary,
                              ),
                            ),
                            Text(
                              vendor.isSettled
                                  ? l10n.settledBadgeLabel
                                  : '${l10n.balanceRemainingLabel}: ${CurrencyUtils.formatPaise(vendor.totalPendingPaise)}',
                              style: ExpressType.labelSmall(
                                color: vendor.isSettled
                                    ? semantic.mila
                                    : semantic.diya,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (vendor.vendorPhone != null &&
                          vendor.vendorPhone!.isNotEmpty)
                        IconButton(
                          icon: Icon(Icons.call_outlined,
                              size: 18, color: semantic.primary),
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              launchPhoneCall(context, vendor.vendorPhone!),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _MiniStat(
                        label: l10n.budgetShortDealLabel,
                        value: CurrencyUtils.formatPaise(vendor.totalAgreedPaise),
                        color: semantic.textPrimary,
                      ),
                      _MiniStat(
                        label: l10n.totalPaidOutLabel,
                        value: CurrencyUtils.formatPaise(vendor.totalPaidPaise),
                        color: semantic.mila,
                      ),
                      _MiniStat(
                        label: l10n.balanceRemainingLabel,
                        value:
                            CurrencyUtils.formatPaise(vendor.totalPendingPaise),
                        color: vendor.totalPendingPaise > 0
                            ? semantic.diya
                            : semantic.mila,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                      ),
                      onPressed: () => vendor.expenses.isNotEmpty
                          ? onAddInstallment(vendor.expenses.firstWhere(
                              (e) => !e.isSettled,
                              orElse: () => vendor.expenses.first,
                            ))
                          : onAddNewForVendor(vendor),
                      icon: const Icon(Icons.add_rounded, size: 16),
                      label: Text(l10n.addInstallmentLabel),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ExpressGroup(
                    children: [
                      for (final exp in vendor.expenses)
                        _ExpenseListTile(
                          expense: exp,
                          onTap: () => onTapExpense(exp),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
      ],
    );
  }
}

class _BorrowedFundsTab extends StatelessWidget {
  final BudgetOverviewStats stats;
  final List<FundArrangement> arrangements;
  final Map<String, String> eventNamesById;
  final int filterMode;
  final ValueChanged<int> onFilterChanged;
  final ValueChanged<FundArrangement> onRecordReturn;
  final ValueChanged<FundArrangement> onTapArrangement;

  const _BorrowedFundsTab({
    required this.stats,
    required this.arrangements,
    required this.eventNamesById,
    required this.filterMode,
    required this.onFilterChanged,
    required this.onRecordReturn,
    required this.onTapArrangement,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final filtered = switch (filterMode) {
      1 => arrangements.where((a) => !a.effectiveIsSettled).toList(),
      2 => arrangements.where((a) => a.effectiveIsSettled).toList(),
      _ => arrangements,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Row(
            children: [
              _MiniStat(
                label: l10n.budgetShortTakenLabel,
                value: CurrencyUtils.formatPaise(stats.totalBorrowedPaise),
                color: semantic.textPrimary,
              ),
              _MiniStat(
                label: l10n.returnedAmountLabel,
                value: CurrencyUtils.formatPaise(stats.totalReturnedPaise),
                color: semantic.mila,
              ),
              _MiniStat(
                label: l10n.returnRemainingLabel,
                value: CurrencyUtils.formatPaise(stats.totalBorrowRemainingPaise),
                color: stats.totalBorrowRemainingPaise > 0
                    ? semantic.diya
                    : semantic.mila,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _TriFilterRow(selected: filterMode, onChanged: onFilterChanged),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          _EmptyStateBox(
            icon: Icons.handshake_outlined,
            message: l10n.noArrangementsYet,
            hint: l10n.budgetNoBorrowedHint,
          )
        else
          for (final arr in filtered) ...[
            ExpressSquish(
              onTap: () => onTapArrangement(arr),
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: semantic.cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: arr.effectiveIsSettled
                        ? semantic.cardBorder
                        : semantic.diyaBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        ExpressBlob(
                          size: 40,
                          color: (arr.effectiveIsSettled
                                  ? semantic.mila
                                  : semantic.diya)
                              .withValues(alpha: 0.14),
                          shape: ExpressShape.cookie,
                          child: Text(
                            arr.lenderName.isNotEmpty
                                ? arr.lenderName.characters.first.toUpperCase()
                                : '?',
                            style: ExpressType.titleMedium(
                              color: arr.effectiveIsSettled
                                  ? semantic.mila
                                  : semantic.diya,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                arr.lenderName,
                                style: ExpressType.titleMedium(
                                  color: semantic.textPrimary,
                                ),
                              ),
                              Text(
                                [
                                  if (arr.eventId != null &&
                                      eventNamesById.containsKey(arr.eventId))
                                    eventNamesById[arr.eventId!]!,
                                  AppDateUtils.formatLocalizedDate(
                                    arr.takenDate,
                                    l10n.locale.languageCode,
                                  ),
                                ].join(' • '),
                                style: ExpressType.bodySmall(
                                  color: semantic.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (arr.lenderPhone?.isNotEmpty ?? false)
                          IconButton(
                            icon: Icon(Icons.call_outlined,
                                size: 18, color: semantic.primary),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                launchPhoneCall(context, arr.lenderPhone!),
                          ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: arr.effectiveIsSettled
                                ? semantic.milaContainer
                                : semantic.diya.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            arr.effectiveIsSettled
                                ? l10n.settledBadgeLabel
                                : CurrencyUtils.formatPaise(arr.remainingPaise),
                            style: ExpressType.labelSmall(
                              color: arr.effectiveIsSettled
                                  ? semantic.mila
                                  : semantic.diya,
                              weight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: arr.progressRatio,
                        minHeight: 5,
                        backgroundColor: semantic.cardSubtleBg,
                        color: arr.effectiveIsSettled
                            ? semantic.mila
                            : semantic.warning,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          '${l10n.budgetShortTakenLabel}: ${CurrencyUtils.formatPaise(arr.totalReturnablePaise)}',
                          style: ExpressType.labelSmall(
                            color: semantic.textSecondary,
                          ),
                        ),
                        Text(
                          '${l10n.returnedAmountLabel}: ${CurrencyUtils.formatPaise(arr.returnedPaise)}',
                          style: ExpressType.labelSmall(color: semantic.mila),
                        ),
                        Text(
                          '${l10n.returnRemainingLabel}: ${CurrencyUtils.formatPaise(arr.remainingPaise)}',
                          style: ExpressType.labelSmall(
                            color: arr.effectiveIsSettled
                                ? semantic.mila
                                : semantic.diya,
                            weight: FontWeight.w800,
                          ),
                        ),
                        if (arr.returnTargetDate?.isNotEmpty ?? false)
                          Text(
                            '${l10n.returnTargetDateLabel}: ${AppDateUtils.formatLocalizedDate(arr.returnTargetDate, l10n.locale.languageCode)}',
                            style: ExpressType.labelSmall(
                              color: semantic.warning,
                            ),
                          ),
                      ],
                    ),
                    if (!arr.effectiveIsSettled) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                          ),
                          onPressed: () => onRecordReturn(arr),
                          icon: const Icon(Icons.reply_rounded, size: 16),
                          label: Text(l10n.recordReturnBtn),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
      ],
    );
  }
}

class _TriFilterRow extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;

  const _TriFilterRow({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [l10n.all, l10n.filterActiveOnly, l10n.filterSettledOnly];
    return Wrap(
      spacing: 8,
      children: [
        for (var i = 0; i < items.length; i++)
          ChoiceChip(
            label: Text(items[i]),
            selected: selected == i,
            onSelected: (_) => onChanged(i),
          ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ExpressType.labelSmall(color: semantic.textSecondary),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: ExpressType.titleSmall(color: color, weight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStateBox extends StatelessWidget {
  final IconData icon;
  final String message;
  final String? hint;

  const _EmptyStateBox({
    required this.icon,
    required this.message,
    this.hint,
  });

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: semantic.cardBorder,
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: semantic.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: semantic.primary.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 14),
          Text(
            message,
            textAlign: TextAlign.center,
            style: ExpressType.bodyMedium(
              color: semantic.textPrimary,
              weight: FontWeight.w600,
            ),
          ),
          if (hint != null) ...[
            const SizedBox(height: 6),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: ExpressType.bodySmall(color: semantic.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}
