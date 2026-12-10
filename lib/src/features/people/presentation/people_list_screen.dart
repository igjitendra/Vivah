import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../../shared/widgets/empty_detail_pane.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../../shared/widgets/profile_share_actions.dart';
import '../../../shared/widgets/vyavahaar_loading.dart';
import '../../../app/app_providers.dart';
import 'person_detail_screen.dart';
import 'widgets/contact_import_sheet.dart';
import 'widgets/people_organize_tab.dart';
import '../services/contacts_service.dart';

enum PeopleSort { nameAsc, mostTransactions, highestReceived, highestGiven, recentlyAdded }
enum PeopleFilter { all, activeOnly, zeroBalance, phoneImported, manual }

/// Advanced Screen displaying the directory of relatives and families/clans
/// Supports Contact Book Import, vCard/CSV Export, Multi-Select Bulk Actions, and Direct Intent Triggers.
class PeopleListScreen extends ConsumerStatefulWidget {
  final VoidCallback onNewPerson;
  final ValueChanged<String>? onOpenPersonDetail;

  const PeopleListScreen({
    super.key,
    required this.onNewPerson,
    this.onOpenPersonDetail,
  });

  @override
  ConsumerState<PeopleListScreen> createState() => _PeopleListScreenState();
}

class _PeopleListScreenState extends ConsumerState<PeopleListScreen> {
  int _currentTab = 0; // 0 = People, 1 = Families
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedPersonId;

  // Filtering & Sorting
  PeopleFilter _activeFilter = PeopleFilter.all;
  PeopleSort _activeSort = PeopleSort.nameAsc;

  // Multi-Select Bulk Mode
  bool _isMultiSelectMode = false;
  final Set<String> _selectedPersonIds = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showShellSnackBar(String message, {Color? backgroundColor}) {
    if (!mounted) return;
    final bottomPad = hasSideRail(context)
        ? 16.0
        : MediaQuery.paddingOf(context).bottom + 84.0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, bottomPad),
      ),
    );
  }

  void _openContactImportSheet() {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: ContactImportSheet(
            onImportCompleted: () {
              ref.invalidate(activePeopleListProvider);
            },
          ),
        ),
      ),
    );
  }

  void _showAddOrEditFamilyDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    Family? existing,
  }) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final descController = TextEditingController(text: existing?.description ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');
    final isEdit = existing != null;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isEdit ? l10n.editFamily : l10n.addNewFamily,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.familyName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: nameController,
                autofocus: isEdit,
                decoration: InputDecoration(
                  hintText: l10n.familyNameHint,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.familyDescription, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: descController,
                decoration: InputDecoration(
                  hintText: l10n.familyDescriptionHint,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.familyNotesLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 6),
              TextField(
                controller: notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: l10n.familyNotesHint,
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final cleanDesc = descController.text.trim();
              final cleanNotes = notesController.text.trim();

              try {
                final repo = ref.read(familiesRepositoryProvider);
                final now = DateTime.now();
                if (isEdit) {
                  await repo.updateFamily(
                    Family(
                      id: existing.id,
                      name: name,
                      description: cleanDesc.isNotEmpty ? cleanDesc : null,
                      notes: cleanNotes.isNotEmpty ? cleanNotes : null,
                      createdAt: existing.createdAt,
                      updatedAt: now,
                      archivedAt: existing.archivedAt,
                    ),
                  );
                } else {
                  await repo.createFamily(
                    Family(
                      id: const Uuid().v4(),
                      name: name,
                      description: cleanDesc.isNotEmpty ? cleanDesc : null,
                      notes: cleanNotes.isNotEmpty ? cleanNotes : null,
                      createdAt: now,
                      updatedAt: now,
                    ),
                  );
                }
                ref.invalidate(activeFamiliesListProvider);

                if (ctx.mounted) Navigator.pop(ctx);
                _showShellSnackBar(
                  isEdit ? l10n.familyUpdatedSuccess : l10n.familySavedSuccess,
                );
              } catch (e) {
                _showShellSnackBar('${l10n.errorGeneric}: $e', backgroundColor: Colors.red);
              }
            },
            child: Text(l10n.save, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ).whenComplete(() {
      nameController.dispose();
      descController.dispose();
      notesController.dispose();
    });
  }

  Future<void> _confirmDeleteFamily(
    BuildContext context,
    WidgetRef ref,
    Family family,
    AppLocalizations l10n, {
    VoidCallback? onDeleted,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmDeleteFamilyTitle),
        content: Text(l10n.confirmDeleteFamilyMsg(family.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await ref.read(familiesRepositoryProvider).archiveFamily(family.id);
      ref.invalidate(activeFamiliesListProvider);
      ref.invalidate(activePeopleListProvider);
      onDeleted?.call();
      _showShellSnackBar(l10n.familyDeletedSuccess);
    } catch (e) {
      _showShellSnackBar('${l10n.errorGeneric}: $e', backgroundColor: Colors.red);
    }
  }

  Future<void> _showAssignMembersSheet(
    BuildContext context,
    Family family,
    AppLocalizations l10n,
  ) async {
    final people = ref.read(activePeopleListProvider).value ?? const <Person>[];
    if (people.isEmpty) return;

    final selectedIds = people
        .where((p) => p.familyId == family.id)
        .map((p) => p.id)
        .toSet();
    final initialIds = Set<String>.from(selectedIds);
    String searchQ = '';

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final filtered = people.where((p) {
            if (searchQ.isEmpty) return true;
            return p.fullName.toLowerCase().contains(searchQ) ||
                (p.village ?? '').toLowerCase().contains(searchQ);
          }).toList();

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.78,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  MediaQuery.viewInsetsOf(sheetCtx).bottom + AppSpacing.md,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l10n.assignMembersToFamily} — ${family.name}',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      onChanged: (v) => setSheetState(() => searchQ = v.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: l10n.searchPeopleHint,
                        prefixIcon: const Icon(Icons.search, size: 18),
                        filled: true,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final p = filtered[idx];
                          final checked = selectedIds.contains(p.id);
                          return CheckboxListTile(
                            value: checked,
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(p.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                            subtitle: p.relationshipLabel != null ? Text(p.relationshipLabel!) : null,
                            onChanged: (v) {
                              setSheetState(() {
                                if (v == true) {
                                  selectedIds.add(p.id);
                                } else {
                                  selectedIds.remove(p.id);
                                }
                              });
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          final toAdd = selectedIds.difference(initialIds).toList();
                          final toRemove = initialIds.difference(selectedIds).toList();
                          final repo = ref.read(peopleRepositoryProvider);
                          if (toAdd.isNotEmpty) {
                            await repo.bulkAssignFamily(toAdd, family.id);
                          }
                          if (toRemove.isNotEmpty) {
                            await repo.bulkAssignFamily(toRemove, null);
                          }
                          ref.invalidate(activePeopleListProvider);
                          if (ctx.mounted) Navigator.pop(ctx);
                          _showShellSnackBar(l10n.familyUpdatedSuccess);
                        },
                        child: Text(l10n.save, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showFamilyMembersSheet(BuildContext context, Family initialFamily, AppLocalizations l10n) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => Consumer(
        builder: (sheetCtx, ref, _) {
          final peopleAsync = ref.watch(activePeopleListProvider);
          final families = ref.watch(activeFamiliesListProvider).asData?.value;
          final family = families?.firstWhere(
                (f) => f.id == initialFamily.id,
                orElse: () => initialFamily,
              ) ??
              initialFamily;

          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.78,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.md),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                family.name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                              ),
                              if (family.description != null && family.description!.isNotEmpty)
                                Text(
                                  family.description!,
                                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                                ),
                              if (family.notes != null && family.notes!.isNotEmpty)
                                Text(
                                  family.notes!,
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.editFamily,
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () => _showAddOrEditFamilyDialog(
                            sheetCtx,
                            ref,
                            l10n,
                            existing: family,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.deleteFamily,
                          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                          onPressed: () => _confirmDeleteFamily(
                            sheetCtx,
                            ref,
                            family,
                            l10n,
                            onDeleted: () {
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    const Divider(height: 18),
                    Flexible(
                      child: peopleAsync.when(
                        loading: () => const VyavahaarSkeletonRows(count: 3),
                        error: (err, _) => Text('${l10n.errorGeneric}: $err'),
                        data: (people) {
                          final members = people.where((p) => p.familyId == family.id).toList();
                          if (members.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Center(
                                child: Text(
                                  l10n.noFamilyMembersYet,
                                  style: const TextStyle(color: Colors.grey, fontSize: 14),
                                ),
                              ),
                            );
                          }
                          return ListView.separated(
                            shrinkWrap: true,
                            itemCount: members.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, idx) {
                              final m = members[idx];
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  child: Text(m.fullName.isNotEmpty ? m.fullName[0] : '?'),
                                ),
                                title: Text(m.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(m.relationshipLabel ?? l10n.relativeDefault),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: l10n.removeFromFamily,
                                      icon: const Icon(Icons.person_remove_outlined, size: 18, color: Colors.grey),
                                      onPressed: () async {
                                        await ref.read(peopleRepositoryProvider).bulkAssignFamily([m.id], null);
                                        ref.invalidate(activePeopleListProvider);
                                      },
                                    ),
                                    const Icon(Icons.chevron_right, size: 18),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.pop(ctx);
                                  widget.onOpenPersonDetail?.call(m.id);
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.group_add_outlined, size: 18),
                        label: Text(l10n.assignMembersToFamily),
                        onPressed: () => _showAssignMembersSheet(sheetCtx, family, l10n),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // Bulk Operations Handlers
  Future<void> _handleBulkAssignFamily(List<Person> allPeople, List<Family> families) async {
    String? chosenFamilyId;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('परिवार असाइन करें (Assign Family)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: DropdownButtonFormField<String?>(
            value: chosenFamilyId,
            hint: const Text('परिवार चुनें'),
            items: [
              const DropdownMenuItem(value: null, child: Text('परिवार से हटाएं (None)')),
              ...families.map((f) => DropdownMenuItem(value: f.id, child: Text(f.name))),
            ],
            onChanged: (val) => setDialogState(() => chosenFamilyId = val),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('रद्द करें')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('असाइन करें')),
          ],
        ),
      ),
    );

    if (confirmed == true) {
      try {
        final repo = ref.read(peopleRepositoryProvider);
        await repo.bulkAssignFamily(_selectedPersonIds.toList(), chosenFamilyId);
        if (!mounted) return;
        setState(() {
          _isMultiSelectMode = false;
          _selectedPersonIds.clear();
        });
        _showShellSnackBar('परिवार सफलतापूर्वक अपडेट किया गया');
      } catch (e) {
        _showShellSnackBar('त्रुटि: $e', backgroundColor: Colors.red);
      }
    }
  }

  Future<void> _handleBulkAddTag() async {
    final tagCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('टैग जोड़ें (Add Tag)', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: tagCtrl,
          decoration: const InputDecoration(hintText: 'उदा. रिश्तेदार, VIP, गांव'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('रद्द करें')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('जोड़ें')),
        ],
      ),
    );

    final tagText = tagCtrl.text.trim();
    tagCtrl.dispose();

    if (confirmed == true && tagText.isNotEmpty) {
      try {
        final repo = ref.read(peopleRepositoryProvider);
        await repo.bulkAddTag(_selectedPersonIds.toList(), tagText);
        if (!mounted) return;
        setState(() {
          _isMultiSelectMode = false;
          _selectedPersonIds.clear();
        });
        _showShellSnackBar('टैग सफलतापूर्वक लगाया गया');
      } catch (e) {
        _showShellSnackBar('त्रुटि: $e', backgroundColor: Colors.red);
      }
    }
  }

  void _openBulkShareSheet(
    List<Person> allPeople,
    Map<String, ({int totalMila, int totalDiya, int count})> personStats,
  ) {
    final selected = allPeople.where((p) => _selectedPersonIds.contains(p.id)).toList();
    if (selected.isEmpty) return;
    ProfileShareActions.showBulkRelativesShareSheet(
      context,
      selected,
      personStats: personStats,
    );
  }

  Future<void> _handleBulkDeleteSelected(AppLocalizations l10n) async {
    if (_selectedPersonIds.isEmpty) return;
    final count = _selectedPersonIds.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.bulkDeleteSelectedTitle),
        content: Text(l10n.bulkDeleteConfirmMsg(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.delete, style: const TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref.read(peopleRepositoryProvider).bulkArchive(_selectedPersonIds.toList());
      ref.invalidate(activePeopleListProvider);
      ref.invalidate(activeFamiliesListProvider);
      ref.invalidate(dashboardSummaryProvider);
      if (!mounted) return;
      setState(() {
        _isMultiSelectMode = false;
        _selectedPersonIds.clear();
      });
      _showShellSnackBar(
        l10n.isEnglish
            ? '$count relative(s) moved to Archive.'
            : '$count रिश्तेदार आर्काइव किए गए।',
      );
    } catch (e) {
      _showShellSnackBar('${l10n.errorGeneric}: $e', backgroundColor: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final l10n = context.l10n;
    final peopleAsync = ref.watch(activePeopleListProvider);
    final familiesAsync = ref.watch(activeFamiliesListProvider);
    final entriesAsync = ref.watch(entriesListProvider(null));

    // Aggregate person-wise transactions for Pro Level Relative Directory
    final Map<String, ({int totalMila, int totalDiya, int count})> personStats = {};
    if (entriesAsync.hasValue) {
      for (final entry in entriesAsync.value!) {
        if (entry.archivedAt != null || entry.status != TransactionStatus.recorded) continue;
        final existing = personStats[entry.personId] ?? (totalMila: 0, totalDiya: 0, count: 0);
        final isReceived = entry.direction == TransactionDirection.received ||
            entry.direction == TransactionDirection.mila;
        final amount = entry.amountPaise ?? 0;
        personStats[entry.personId] = (
          totalMila: existing.totalMila + (isReceived ? amount : 0),
          totalDiya: existing.totalDiya + (!isReceived ? amount : 0),
          count: existing.count + 1,
        );
      }
    }

    final scaffoldBg = theme.scaffoldBackgroundColor;
    final cardBg = isDark ? theme.colorScheme.surface : Colors.white;
    final cardBorder = isDark ? const Color(0xFF262E3D) : const Color(0xFFE2E8F0);
    final searchBg = isDark ? const Color(0xFF161A24) : const Color(0xFFF1F5F9);
    final textPrimary = theme.colorScheme.onSurface;
    final textSecondary = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final primaryAccent = theme.colorScheme.primary;
    final wide = isWideLayout(context);

    final masterList = Column(
      children: [
        // Multi-Select Top Bar OR Standard Tab Bar
        if (_isMultiSelectMode)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
            color: primaryAccent.withValues(alpha: 0.15),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() {
                    _isMultiSelectMode = false;
                    _selectedPersonIds.clear();
                  }),
                ),
                Text(
                  '${_selectedPersonIds.length} चयनित',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textPrimary),
                ),
                const Spacer(),
                peopleAsync.when(
                  data: (people) {
                    final allSelected = people.isNotEmpty && _selectedPersonIds.length == people.length;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: allSelected ? 'चयन हटाएं' : 'सभी चुनें',
                          icon: Icon(
                            allSelected ? Icons.deselect_outlined : Icons.select_all_rounded,
                            size: 20,
                          ),
                          onPressed: people.isEmpty
                              ? null
                              : () => setState(() {
                                    if (allSelected) {
                                      _selectedPersonIds.clear();
                                    } else {
                                      _selectedPersonIds.addAll(people.map((p) => p.id));
                                    }
                                  }),
                        ),
                        IconButton(
                          tooltip: l10n.shareContactAction,
                          icon: Icon(Icons.share_rounded, size: 20, color: primaryAccent),
                          onPressed: _selectedPersonIds.isEmpty
                              ? null
                              : () => _openBulkShareSheet(people, personStats),
                        ),
                        IconButton(
                          tooltip: l10n.deletePerson,
                          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                          onPressed: _selectedPersonIds.isEmpty ? null : () => _handleBulkDeleteSelected(l10n),
                        ),
                        familiesAsync.when(
                          data: (fams) => PopupMenuButton<String>(
                            useRootNavigator: true,
                            icon: const Icon(Icons.more_vert, size: 20),
                            onSelected: (val) {
                              if (val == 'share') _openBulkShareSheet(people, personStats);
                              if (val == 'family') _handleBulkAssignFamily(people, fams);
                              if (val == 'tag') _handleBulkAddTag();
                              if (val == 'delete') _handleBulkDeleteSelected(l10n);
                            },
                            itemBuilder: (ctx) => [
                              PopupMenuItem(value: 'share', child: Text(l10n.shareContactAction)),
                              const PopupMenuItem(value: 'family', child: Text('परिवार से जोड़ें')),
                              const PopupMenuItem(value: 'tag', child: Text('टैग लगाएं')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(l10n.deletePerson, style: const TextStyle(color: Colors.red)),
                              ),
                            ],
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                    );
                  },
                  loading: () => const SizedBox.shrink(),
                  error: (_, __) => const SizedBox.shrink(),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 8),
            decoration: BoxDecoration(
              color: cardBg,
              border: Border(bottom: BorderSide(color: cardBorder, width: 1)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<int>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text(
                          l10n.peopleTab,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        icon: const Icon(Icons.person, size: 15),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text(
                          l10n.familiesTab,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        icon: const Icon(Icons.family_restroom, size: 15),
                      ),
                      ButtonSegment(
                        value: 2,
                        label: Text(
                          l10n.organizeTab,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                        icon: const Icon(Icons.folder_copy_outlined, size: 15),
                      ),
                    ],
                    selected: {_currentTab},
                    onSelectionChanged: (set) => setState(() => _currentTab = set.first),
                    style: const ButtonStyle(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                if (_currentTab == 0) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'संपर्क आयात करें',
                    icon: Icon(Icons.person_add_alt_1, color: primaryAccent),
                    onPressed: _openContactImportSheet,
                  ),
                ],
              ],
            ),
          ),

        // Search Bar & Filter Chips
        if (_currentTab == 0)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: cardBg,
              border: Border(bottom: BorderSide(color: cardBorder, width: 1)),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: searchBg,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: cardBorder),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                          style: TextStyle(fontSize: 14, color: textPrimary),
                          decoration: InputDecoration(
                            hintText: l10n.searchPeopleHint,
                            hintStyle: TextStyle(fontSize: 13, color: textSecondary),
                            prefixIcon: Icon(Icons.search, color: textSecondary, size: 20),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: Icon(Icons.clear, color: textSecondary, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            filled: false,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Pro Smart Sort Button
                    Container(
                      decoration: BoxDecoration(
                        color: _activeSort != PeopleSort.nameAsc ? primaryAccent.withValues(alpha: 0.15) : searchBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: _activeSort != PeopleSort.nameAsc ? primaryAccent : cardBorder),
                      ),
                      child: PopupMenuButton<PeopleSort>(
                        useRootNavigator: true,
                        tooltip: 'सॉर्ट करें',
                        icon: Icon(
                          Icons.sort_rounded,
                          color: _activeSort != PeopleSort.nameAsc ? primaryAccent : textSecondary,
                          size: 20,
                        ),
                        initialValue: _activeSort,
                        onSelected: (sort) => setState(() => _activeSort = sort),
                        itemBuilder: (ctx) => [
                          PopupMenuItem(
                            value: PeopleSort.nameAsc,
                            child: Row(
                              children: [
                                Icon(Icons.sort_by_alpha, size: 18, color: _activeSort == PeopleSort.nameAsc ? primaryAccent : textSecondary),
                                const SizedBox(width: 8),
                                const Text('नाम (A-Z)'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: PeopleSort.mostTransactions,
                            child: Row(
                              children: [
                                Icon(Icons.trending_up, size: 18, color: _activeSort == PeopleSort.mostTransactions ? primaryAccent : textSecondary),
                                const SizedBox(width: 8),
                                const Text('सर्वाधिक लेन-देन'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: PeopleSort.highestReceived,
                            child: Row(
                              children: [
                                Icon(Icons.arrow_downward, size: 18, color: _activeSort == PeopleSort.highestReceived ? AppColors.milaGreen : textSecondary),
                                const SizedBox(width: 8),
                                const Text('सर्वाधिक मिला'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: PeopleSort.highestGiven,
                            child: Row(
                              children: [
                                Icon(Icons.arrow_upward, size: 18, color: _activeSort == PeopleSort.highestGiven ? AppColors.diyaRed : textSecondary),
                                const SizedBox(width: 8),
                                const Text('सर्वाधिक दिया'),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            value: PeopleSort.recentlyAdded,
                            child: Row(
                              children: [
                                Icon(Icons.access_time, size: 18, color: _activeSort == PeopleSort.recentlyAdded ? primaryAccent : textSecondary),
                                const SizedBox(width: 8),
                                const Text('हाल ही में जोड़े गए'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Pro Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: l10n.all,
                        isSelected: _activeFilter == PeopleFilter.all,
                        onTap: () => setState(() => _activeFilter = PeopleFilter.all),
                        primaryAccent: primaryAccent,
                        cardBorder: cardBorder,
                        textSecondary: textSecondary,
                      ),
                      _buildFilterChip(
                        label: 'सक्रिय लेन-देन',
                        isSelected: _activeFilter == PeopleFilter.activeOnly,
                        onTap: () => setState(() => _activeFilter = PeopleFilter.activeOnly),
                        primaryAccent: primaryAccent,
                        cardBorder: cardBorder,
                        textSecondary: textSecondary,
                      ),
                      _buildFilterChip(
                        label: 'बिना लेन-देन',
                        isSelected: _activeFilter == PeopleFilter.zeroBalance,
                        onTap: () => setState(() => _activeFilter = PeopleFilter.zeroBalance),
                        primaryAccent: primaryAccent,
                        cardBorder: cardBorder,
                        textSecondary: textSecondary,
                      ),
                      _buildFilterChip(
                        label: 'फ़ोन से आयातित',
                        isSelected: _activeFilter == PeopleFilter.phoneImported,
                        onTap: () => setState(() => _activeFilter = PeopleFilter.phoneImported),
                        primaryAccent: primaryAccent,
                        cardBorder: cardBorder,
                        textSecondary: textSecondary,
                      ),
                      _buildFilterChip(
                        label: 'मैन्युअल प्रविष्टि',
                        isSelected: _activeFilter == PeopleFilter.manual,
                        onTap: () => setState(() => _activeFilter = PeopleFilter.manual),
                        primaryAccent: primaryAccent,
                        cardBorder: cardBorder,
                        textSecondary: textSecondary,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: cardBg,
              border: Border(bottom: BorderSide(color: cardBorder, width: 1)),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: searchBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: cardBorder),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                style: TextStyle(fontSize: 14, color: textPrimary),
                decoration: InputDecoration(
                  hintText: l10n.searchPeopleHint,
                  hintStyle: TextStyle(fontSize: 13, color: textSecondary),
                  prefixIcon: Icon(Icons.search, color: textSecondary, size: 20),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(Icons.clear, color: textSecondary, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  border: InputBorder.none,
                ),
              ),
            ),
          ),

        // Tab Content
        Expanded(
          child: _currentTab == 0
              ? _buildPeopleTab(
                  peopleAsync: peopleAsync,
                  personStats: personStats,
                  cardBg: cardBg,
                  cardBorder: cardBorder,
                  primaryAccent: primaryAccent,
                  textPrimary: textPrimary,
                  textSecondary: textSecondary,
                  wide: wide,
                  isDark: isDark,
                  l10n: l10n,
                )
              : _currentTab == 1
                  ? _buildFamiliesTab(
                      familiesAsync: familiesAsync,
                      peopleAsync: peopleAsync,
                      cardBg: cardBg,
                      cardBorder: cardBorder,
                      primaryAccent: primaryAccent,
                      textPrimary: textPrimary,
                      textSecondary: textSecondary,
                      l10n: l10n,
                    )
                  : PeopleOrganizeTab(
                      people: peopleAsync.value ?? const [],
                      onOpenPersonDetail: (id) {
                        if (wide) {
                          setState(() => _selectedPersonId = id);
                        } else {
                          widget.onOpenPersonDetail?.call(id);
                        }
                      },
                    ),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: scaffoldBg,
      appBar: AppBar(
        title: Text(
          l10n.peopleTitle,
          style: TextStyle(
            color: textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: -0.2,
          ),
        ),
        backgroundColor: cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        shape: const Border(),
        iconTheme: IconThemeData(color: textPrimary),
        actions: [
          IconButton(
            tooltip: l10n.scanVyavahaarQr,
            icon: Icon(Icons.qr_code_scanner_rounded, color: primaryAccent),
            onPressed: () => context.push('/scan-event'),
          ),
          if (_currentTab == 0 && !_isMultiSelectMode)
            IconButton(
              tooltip: 'मल्टी-सेलेक्ट मोड',
              icon: Icon(Icons.checklist, color: textPrimary),
              onPressed: () => setState(() => _isMultiSelectMode = true),
            ),
        ],
      ),
      floatingActionButton: wide
          ? null
          : Padding(
              padding: const EdgeInsets.only(bottom: 75),
              child: ExpressSquish(
                scale: 0.94,
                onTap: _currentTab == 0
                    ? widget.onNewPerson
                    : (_currentTab == 1
                        ? () => _showAddOrEditFamilyDialog(context, ref, l10n)
                        : () => showCreateOrEditOrganizerFolderDialog(
                              context: context,
                              ref: ref,
                            )),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    color: primaryAccent,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: primaryAccent.withValues(alpha: 0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        _currentTab == 0
                            ? l10n.newPerson
                            : (_currentTab == 1 ? l10n.newFamily : l10n.newFolderBtn),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      body: wide
          ? Row(
              children: [
                SizedBox(
                  width: 440,
                  child: masterList,
                ),
                VerticalDivider(width: 1, thickness: 1, color: cardBorder),
                Expanded(
                  child: _selectedPersonId != null
                      ? PersonDetailScreen(
                          key: ValueKey(_selectedPersonId),
                          personId: _selectedPersonId!,
                          showBackButton: false,
                          onClose: () => setState(() => _selectedPersonId = null),
                        )
                      : EmptyDetailPane(
                          title: l10n.selectPersonToViewDetails,
                          icon: Icons.person_pin_outlined,
                          actionLabel: l10n.newPerson,
                          onAction: widget.onNewPerson,
                        ),
                ),
              ],
            )
          : masterList,
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required Color primaryAccent,
    required Color cardBorder,
    required Color textSecondary,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? primaryAccent.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? primaryAccent : cardBorder,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected ? primaryAccent : textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleRefreshPeopleAndFamilies() => runVyavahaarRefresh(() async {
        ref.invalidate(activePeopleListProvider);
        ref.invalidate(activeFamiliesListProvider);
        ref.invalidate(entriesListProvider(null));
        await Future.wait([
          ref.read(activePeopleListProvider.future),
          ref.read(activeFamiliesListProvider.future),
        ]);
      });

  Widget _buildPeopleTab({
    required AsyncValue<List<Person>> peopleAsync,
    required Map<String, ({int totalMila, int totalDiya, int count})> personStats,
    required Color cardBg,
    required Color cardBorder,
    required Color primaryAccent,
    required Color textPrimary,
    required Color textSecondary,
    required bool wide,
    required bool isDark,
    required AppLocalizations l10n,
  }) {
    return VyavahaarReloadSwitcher(
      child: peopleAsync.when(
        loading: () => const VyavahaarSkeletonList(
          key: ValueKey('people_loading'),
        ),
        error: (err, stack) => Center(
          key: const ValueKey('people_error'),
          child: Text('${l10n.errorGeneric}: $err', style: const TextStyle(color: Colors.red)),
        ),
      data: (people) {
        var filtered = people.where((p) {
          // Search
          if (_searchQuery.isNotEmpty) {
            final match = p.fullName.toLowerCase().contains(_searchQuery) ||
                (p.phoneNumber ?? '').contains(_searchQuery) ||
                p.secondaryPhones.any((sec) => sec.contains(_searchQuery)) ||
                (p.address ?? '').toLowerCase().contains(_searchQuery) ||
                (p.village ?? '').toLowerCase().contains(_searchQuery) ||
                (p.relationshipLabel ?? '').toLowerCase().contains(_searchQuery);
            if (!match) return false;
          }

          // Source & Ledger Activity filter
          final stats = personStats[p.id];
          final hasTransactions = stats != null && stats.count > 0;
          if (_activeFilter == PeopleFilter.activeOnly && !hasTransactions) return false;
          if (_activeFilter == PeopleFilter.zeroBalance && hasTransactions) return false;
          if (_activeFilter == PeopleFilter.phoneImported && !p.isPhoneImported) return false;
          if (_activeFilter == PeopleFilter.manual && p.isPhoneImported) return false;

          return true;
        }).toList();

        // Pro Smart Multi-Sorting
        switch (_activeSort) {
          case PeopleSort.nameAsc:
            filtered.sort((a, b) => a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase()));
            break;
          case PeopleSort.mostTransactions:
            filtered.sort((a, b) {
              final countA = personStats[a.id]?.count ?? 0;
              final countB = personStats[b.id]?.count ?? 0;
              if (countB != countA) return countB.compareTo(countA);
              return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
            });
            break;
          case PeopleSort.highestReceived:
            filtered.sort((a, b) {
              final milaA = personStats[a.id]?.totalMila ?? 0;
              final milaB = personStats[b.id]?.totalMila ?? 0;
              if (milaB != milaA) return milaB.compareTo(milaA);
              return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
            });
            break;
          case PeopleSort.highestGiven:
            filtered.sort((a, b) {
              final diyaA = personStats[a.id]?.totalDiya ?? 0;
              final diyaB = personStats[b.id]?.totalDiya ?? 0;
              if (diyaB != diyaA) return diyaB.compareTo(diyaA);
              return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
            });
            break;
          case PeopleSort.recentlyAdded:
            filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
            break;
        }

        if (filtered.isEmpty) {
          return VyavahaarRefreshWrapper(
            key: const ValueKey('people_empty'),
            ensureScrollable: true,
            onRefresh: _handleRefreshPeopleAndFamilies,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: cardBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: cardBorder),
                    ),
                    child: Icon(Icons.people_outline, size: 48, color: textSecondary.withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.noPeopleFound, style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    _searchQuery.isNotEmpty
                        ? 'कोई व्यक्ति नहीं मिला'
                        : 'नया व्यक्ति जोड़ें या संपर्क आयात करें',
                    style: TextStyle(color: textSecondary, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        return VyavahaarRefreshWrapper(
          key: ValueKey('people_list_${_activeFilter.name}_${filtered.length}'),
          onRefresh: _handleRefreshPeopleAndFamilies,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.only(
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.md,
              bottom: wide ? AppSpacing.md : AppSpacing.floatingTabBottomPadding + 20,
            ),
            itemCount: filtered.length,
          itemBuilder: (context, index) {
            final p = filtered[index];
            final isSelected = wide && _selectedPersonId == p.id;
            final isMultiChecked = _selectedPersonIds.contains(p.id);
            final stats = personStats[p.id];

            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ExpressCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                radius: 16,
                color: isSelected ? primaryAccent.withValues(alpha: 0.1) : cardBg,
                borderColor: isSelected ? primaryAccent : cardBorder,
                borderWidth: isSelected ? 2.0 : 1.0,
                elevation: isSelected ? 2 : 0,
                onLongPress: () {
                  setState(() {
                    _isMultiSelectMode = true;
                    _selectedPersonIds.add(p.id);
                  });
                },
                onTap: () {
                  if (_isMultiSelectMode) {
                    setState(() {
                      if (isMultiChecked) {
                        _selectedPersonIds.remove(p.id);
                        if (_selectedPersonIds.isEmpty) _isMultiSelectMode = false;
                      } else {
                        _selectedPersonIds.add(p.id);
                      }
                    });
                  } else if (wide) {
                    setState(() => _selectedPersonId = p.id);
                  } else {
                    widget.onOpenPersonDetail?.call(p.id);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (_isMultiSelectMode) ...[
                          Checkbox(
                            value: isMultiChecked,
                            activeColor: primaryAccent,
                            onChanged: (v) {
                              setState(() {
                                if (v == true) {
                                  _selectedPersonIds.add(p.id);
                                } else {
                                  _selectedPersonIds.remove(p.id);
                                  if (_selectedPersonIds.isEmpty) _isMultiSelectMode = false;
                                }
                              });
                            },
                          ),
                          const SizedBox(width: 4),
                        ],

                        // Avatar with Initials
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: primaryAccent.withValues(alpha: 0.15),
                          child: Text(
                            p.initials,
                            style: TextStyle(color: primaryAccent, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Details
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p.displayName,
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: textPrimary),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (p.isPhoneImported) ...[
                                    const SizedBox(width: 4),
                                    Tooltip(
                                      message: 'फ़ोन संपर्क से आयातित',
                                      child: Icon(Icons.contacts, size: 14, color: primaryAccent),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (p.relationshipLabel != null)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: primaryAccent.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        p.relationshipLabel!,
                                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: primaryAccent),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  if (p.village != null && p.village!.isNotEmpty)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        p.village!,
                                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFFB45309)),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  if (p.phoneNumber != null)
                                    Text(
                                      p.phoneNumber!,
                                      style: TextStyle(color: textSecondary, fontSize: 12),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    )
                                  else if (p.address != null)
                                    Text(
                                      p.address!,
                                      style: TextStyle(color: textSecondary, fontSize: 12),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Direct Intent Quick Action Buttons (Call, WhatsApp, Add Transaction)
                        if (!_isMultiSelectMode) ...[
                          if (p.phoneNumber != null && p.phoneNumber!.isNotEmpty) ...[
                            IconButton(
                              icon: const Icon(Icons.phone_outlined, size: 19, color: Colors.green),
                              tooltip: l10n.callAction,
                              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                              padding: EdgeInsets.zero,
                              onPressed: () => ContactsService.callPhone(p.phoneNumber!),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chat_bubble_outline, size: 19, color: Colors.teal),
                              tooltip: l10n.whatsappAction,
                              constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                              padding: EdgeInsets.zero,
                              onPressed: () => ContactsService.openWhatsApp(p.phoneNumber!),
                            ),
                          ],
                          IconButton(
                            icon: Icon(Icons.share_outlined, size: 19, color: textSecondary),
                            tooltip: l10n.shareRelativeTitle,
                            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                            padding: EdgeInsets.zero,
                            onPressed: () => ProfileShareActions.showRelativeShareSheet(context, p),
                          ),
                          PopupMenuButton<String>(
                            useRootNavigator: true,
                            tooltip: 'व्यवहार जोड़ें',
                            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                            padding: EdgeInsets.zero,
                            icon: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: primaryAccent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.add, size: 16, color: primaryAccent),
                            ),
                            onSelected: (val) {
                              if (val == 'received') {
                                context.push('/entry/new?direction=received&personId=${p.id}');
                              } else if (val == 'given') {
                                context.push('/entry/new?direction=given&personId=${p.id}');
                              }
                            },
                            itemBuilder: (ctx) => [
                              const PopupMenuItem(
                                value: 'received',
                                child: Row(
                                  children: [
                                    Icon(Icons.arrow_downward, size: 16, color: AppColors.milaGreen),
                                    SizedBox(width: 8),
                                    Text('+ मिला दर्ज करें', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.milaGreen, fontSize: 13)),
                                  ],
                                ),
                              ),
                              const PopupMenuItem(
                                value: 'given',
                                child: Row(
                                  children: [
                                    Icon(Icons.arrow_upward, size: 16, color: AppColors.diyaRed),
                                    SizedBox(width: 8),
                                    Text('+ दिया दर्ज करें', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.diyaRed, fontSize: 13)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),

                    // Pro Financial Ledger Snapshot Row
                    if (stats != null && stats.count > 0) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF131720) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: cardBorder.withValues(alpha: 0.7)),
                        ),
                        child: Row(
                          children: [
                            if (stats.totalMila > 0) ...[
                              const Icon(Icons.arrow_downward, size: 12, color: AppColors.milaGreen),
                              const SizedBox(width: 3),
                              Text(
                                'मिला: ${CurrencyUtils.formatPaise(stats.totalMila)}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.milaGreen),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (stats.totalDiya > 0) ...[
                              const Icon(Icons.arrow_upward, size: 12, color: AppColors.diyaRed),
                              const SizedBox(width: 3),
                              Text(
                                'दिया: ${CurrencyUtils.formatPaise(stats.totalDiya)}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.diyaRed),
                              ),
                            ],
                            if (stats.totalMila == 0 && stats.totalDiya == 0)
                              Text(
                                'उपहार / वस्तु (${stats.count})',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: textSecondary),
                              ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: primaryAccent.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${stats.count} व्यवहार',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: primaryAccent),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    ),
    );
  }

  Widget _buildFamiliesTab({
    required AsyncValue<List<Family>> familiesAsync,
    required AsyncValue<List<Person>> peopleAsync,
    required Color cardBg,
    required Color cardBorder,
    required Color primaryAccent,
    required Color textPrimary,
    required Color textSecondary,
    required AppLocalizations l10n,
  }) {
    final allPeople = peopleAsync.asData?.value ?? const <Person>[];
    final Map<String, int> memberCounts = {};
    for (final p in allPeople) {
      if (p.familyId != null && p.familyId!.isNotEmpty) {
        memberCounts[p.familyId!] = (memberCounts[p.familyId!] ?? 0) + 1;
      }
    }

    return VyavahaarReloadSwitcher(
      child: familiesAsync.when(
        loading: () => const VyavahaarSkeletonList(
          key: ValueKey('families_loading'),
        ),
        error: (err, stack) => Center(
          key: const ValueKey('families_error'),
          child: Text('${l10n.errorGeneric}: $err', style: const TextStyle(color: Colors.red)),
        ),
      data: (families) {
        final filtered = families.where((f) {
          if (_searchQuery.isEmpty) return true;
          return f.name.toLowerCase().contains(_searchQuery) ||
              (f.description ?? '').toLowerCase().contains(_searchQuery) ||
              (f.notes ?? '').toLowerCase().contains(_searchQuery);
        }).toList();

        if (filtered.isEmpty) {
          return VyavahaarRefreshWrapper(
            key: const ValueKey('families_empty'),
            ensureScrollable: true,
            onRefresh: _handleRefreshPeopleAndFamilies,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: cardBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: cardBorder),
                    ),
                    child: Icon(Icons.family_restroom, size: 48, color: textSecondary.withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.noFamiliesFound, style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          );
        }

        return VyavahaarRefreshWrapper(
          key: ValueKey('families_list_${filtered.length}'),
          onRefresh: _handleRefreshPeopleAndFamilies,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.floatingTabBottomPadding + 20,
            ),
            itemCount: filtered.length,
          itemBuilder: (context, index) {
            final f = filtered[index];
            final memberCount = memberCounts[f.id] ?? 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: ExpressCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                radius: 16,
                color: cardBg,
                borderColor: cardBorder,
                elevation: 0,
                onTap: () => _showFamilyMembersSheet(context, f, l10n),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: primaryAccent.withValues(alpha: 0.15),
                      child: Icon(Icons.family_restroom, color: primaryAccent, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.name,
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textPrimary),
                          ),
                          const SizedBox(height: 3),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (f.description != null && f.description!.isNotEmpty)
                                Text(
                                  f.description!,
                                  style: TextStyle(color: textSecondary, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: primaryAccent.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '$memberCount ${l10n.membersCount}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: primaryAccent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.editFamily,
                      icon: Icon(Icons.edit_outlined, color: textSecondary, size: 19),
                      constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                      padding: EdgeInsets.zero,
                      onPressed: () => _showAddOrEditFamilyDialog(context, ref, l10n, existing: f),
                    ),
                    PopupMenuButton<String>(
                      useRootNavigator: true,
                      icon: Icon(Icons.more_vert, color: textSecondary, size: 19),
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 34),
                      padding: EdgeInsets.zero,
                      onSelected: (val) {
                        if (val == 'members') _showFamilyMembersSheet(context, f, l10n);
                        if (val == 'edit') _showAddOrEditFamilyDialog(context, ref, l10n, existing: f);
                        if (val == 'delete') _confirmDeleteFamily(context, ref, f, l10n);
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(value: 'edit', child: Text(l10n.editFamily)),
                        PopupMenuItem(value: 'members', child: Text(l10n.assignMembersToFamily)),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(l10n.deleteFamily, style: const TextStyle(color: Colors.red)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        );
      },
    ),
    );
  }
}
