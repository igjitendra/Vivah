import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../app/app_providers.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/utils/desktop_share_helper.dart';
import '../../../../domain/entities/entities.dart';
import '../../data/people_organizer_repository.dart';

/// Opens Create or Edit dialog for a Road/Route or Custom Organizer Folder.
Future<OrganizerFolder?> showCreateOrEditOrganizerFolderDialog({
  required BuildContext context,
  required WidgetRef ref,
  OrganizerFolder? existing,
}) async {
  final l10n = AppLocalizations.of(context);
  final semantic = AppSemanticColors.of(context);
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final noteCtrl = TextEditingController(text: existing?.note ?? '');
  OrganizerFolderKind kind = existing?.kind ?? OrganizerFolderKind.road;
  OrganizerFolder? createdOrUpdated;

  await showDialog<void>(
    context: context,
    builder: (dlgCtx) => StatefulBuilder(
      builder: (ctx, setDlgState) => AlertDialog(
        backgroundColor: semantic.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          existing == null ? l10n.newFolderBtn : l10n.editFolderBtn,
          style: TextStyle(
            color: semantic.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      avatar: const Icon(Icons.add_road_rounded, size: 16),
                      label: Text(
                        l10n.folderKindRoad,
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: kind == OrganizerFolderKind.road,
                      onSelected: (_) =>
                          setDlgState(() => kind = OrganizerFolderKind.road),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ChoiceChip(
                      avatar: const Icon(Icons.folder_outlined, size: 16),
                      label: Text(
                        l10n.folderKindCustom,
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: kind == OrganizerFolderKind.custom,
                      onSelected: (_) =>
                          setDlgState(() => kind = OrganizerFolderKind.custom),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameCtrl,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: l10n.folderNameLabel,
                  hintText: l10n.folderNameHint,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: InputDecoration(labelText: l10n.folderNoteHint),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () async {
              final clean = nameCtrl.text.trim();
              if (clean.isEmpty) return;
              final notifier = ref.read(peopleOrganizerProvider.notifier);
              if (existing == null) {
                createdOrUpdated = await notifier.createFolder(
                  name: clean,
                  kind: kind,
                  note: noteCtrl.text,
                );
              } else {
                await notifier.updateFolder(
                  id: existing.id,
                  name: clean,
                  kind: kind,
                  note: noteCtrl.text,
                );
                createdOrUpdated = existing.copyWith(name: clean, kind: kind);
              }
              if (dlgCtx.mounted) Navigator.pop(dlgCtx);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    ),
  );

  nameCtrl.dispose();
  noteCtrl.dispose();
  return createdOrUpdated;
}

/// Interactive Organize Tab inside People Screen:
/// 0: Road & Custom Folders (select relatives one-by-one + drag / move up-down)
/// 1: Relationships Grouping (auto grouped by relationshipLabel + 1-tap relation setter)
/// 2: Villages & Areas Grouping (auto grouped by village/city + add group to route)
class PeopleOrganizeTab extends ConsumerStatefulWidget {
  final List<Person> people;
  final ValueChanged<String> onOpenPersonDetail;

  const PeopleOrganizeTab({
    super.key,
    required this.people,
    required this.onOpenPersonDetail,
  });

  @override
  ConsumerState<PeopleOrganizeTab> createState() => _PeopleOrganizeTabState();
}

class _PeopleOrganizeTabState extends ConsumerState<PeopleOrganizeTab> {
  int _subView = 0; // 0 = Roads/Folders, 1 = Relationships, 2 = Villages
  final Set<String> _expandedKeys = {};

  Future<void> _callPhone(String? phone) async {
    final clean = (phone ?? '').trim();
    if (clean.isEmpty) return;
    try {
      await launchUrl(Uri(scheme: 'tel', path: clean));
    } catch (_) {}
  }

  Future<void> _openAddRelativesPicker(OrganizerFolder folder) async {
    final l10n = AppLocalizations.of(context);
    final semantic = AppSemanticColors.of(context);
    final notifier = ref.read(peopleOrganizerProvider.notifier);

    final selected = folder.items.map((i) => i.personId).toList();
    final selectedSet = selected.toSet();
    final orderedAdditions = <String>[];
    String query = '';
    String? areaFilter;
    final areas = PeopleGroupingHelper.groupByArea(
      widget.people,
      l10n.unassignedRelation,
    ).where((g) => !g.isUnassigned).map((g) => g.area).toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: semantic.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final sortedPeople = List<Person>.from(widget.people)
            ..sort((a, b) => a.fullName.compareTo(b.fullName));
          final filtered = sortedPeople.where((p) {
            if (areaFilter != null &&
                PeopleGroupingHelper.areaLabelOf(p)?.toLowerCase() !=
                    areaFilter!.toLowerCase()) {
              return false;
            }
            if (query.isEmpty) return true;
            final q = query.toLowerCase();
            return p.fullName.toLowerCase().contains(q) ||
                (p.village ?? '').toLowerCase().contains(q) ||
                (p.address ?? '').toLowerCase().contains(q) ||
                (p.relationshipLabel ?? '').toLowerCase().contains(q) ||
                (p.phoneNumber ?? '').contains(q);
          }).toList();

          return SizedBox(
            height: MediaQuery.sizeOf(ctx).height * 0.85,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: semantic.cardBorder,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              folder.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: semantic.textPrimary,
                              ),
                            ),
                            Text(
                              '${selectedSet.length} / ${widget.people.length}',
                              style: TextStyle(
                                fontSize: 12,
                                color: semantic.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: () async {
                          final existingKept = selected
                              .where(selectedSet.contains)
                              .toList();
                          final finalIds = [
                            ...existingKept,
                            ...orderedAdditions.where(
                              (id) =>
                                  selectedSet.contains(id) &&
                                  !existingKept.contains(id),
                            ),
                          ];
                          await notifier.setFolderMembers(folder.id, finalIds);
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: Text(l10n.save),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setModalState(() => query = v.trim()),
                    decoration: InputDecoration(
                      hintText: l10n.searchPeopleHint,
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      isDense: true,
                    ),
                  ),
                ),
                if (areas.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(l10n.all),
                            selected: areaFilter == null,
                            onSelected: (_) =>
                                setModalState(() => areaFilter = null),
                          ),
                        ),
                        for (final area in areas)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              label: Text(area),
                              selected: areaFilter == area,
                              onSelected: (_) => setModalState(
                                () =>
                                    areaFilter = areaFilter == area ? null : area,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final p = filtered[i];
                      final isSel = selectedSet.contains(p.id);
                      final area = PeopleGroupingHelper.areaLabelOf(p);
                      return InkWell(
                        onTap: () {
                          setModalState(() {
                            if (isSel) {
                              selectedSet.remove(p.id);
                              orderedAdditions.remove(p.id);
                            } else {
                              selectedSet.add(p.id);
                              orderedAdditions.add(p.id);
                            }
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSel
                                ? semantic.primary.withValues(alpha: 0.1)
                                : semantic.cardSubtleBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSel ? semantic.primary : semantic.cardBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isSel
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: isSel
                                    ? semantic.primary
                                    : semantic.textSecondary,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: semantic.textPrimary,
                                      ),
                                    ),
                                    if (area != null ||
                                        (p.relationshipLabel?.isNotEmpty ??
                                            false))
                                      Text(
                                        [
                                          if (p.relationshipLabel?.isNotEmpty ??
                                              false)
                                            p.relationshipLabel!,
                                          if (area != null) area,
                                        ].join(' • '),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: semantic.textSecondary,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _openFolderOrderSheet(String folderId) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      useSafeArea: true,
      backgroundColor: AppSemanticColors.of(context).cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _FolderStopsSheet(
        folderId: folderId,
        allPeople: widget.people,
        onAddRelatives: (folder) => _openAddRelativesPicker(folder),
        onOpenPerson: widget.onOpenPersonDetail,
        onCallPhone: _callPhone,
      ),
    );
  }

  Future<void> _pickFolderAndAddGroup(
    String suggestedName,
    List<Person> groupPeople,
  ) async {
    final l10n = AppLocalizations.of(context);
    final semantic = AppSemanticColors.of(context);
    final folders = ref.read(peopleOrganizerProvider);
    final notifier = ref.read(peopleOrganizerProvider.notifier);
    final ids = groupPeople.map((p) => p.id).toList();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: semantic.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${l10n.addGroupToFolderBtn} ($suggestedName)',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: semantic.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final created = await showCreateOrEditOrganizerFolderDialog(
                    context: context,
                    ref: ref,
                  );
                  if (created != null) {
                    await notifier.addPeopleToFolder(created.id, ids);
                  }
                },
                icon: const Icon(Icons.add_road_rounded),
                label: Text(l10n.newFolderBtn),
              ),
              if (folders.isNotEmpty) ...[
                const SizedBox(height: 10),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: folders.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, i) {
                      final f = folders[i];
                      return InkWell(
                        onTap: () async {
                          await notifier.addPeopleToFolder(f.id, ids);
                          if (ctx.mounted) Navigator.pop(ctx);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('${f.name} (+${ids.length})')),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          decoration: BoxDecoration(
                            color: semantic.cardSubtleBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: semantic.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                f.kind == OrganizerFolderKind.road
                                    ? Icons.add_road_rounded
                                    : Icons.folder_outlined,
                                size: 18,
                                color: semantic.primary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  f.name,
                                  style: TextStyle(
                                    color: semantic.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${f.totalCount}',
                                style: TextStyle(
                                  color: semantic.textSecondary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAssignRelationSheet(Person person) async {
    final l10n = AppLocalizations.of(context);
    final semantic = AppSemanticColors.of(context);
    final ctrl = TextEditingController(text: person.relationshipLabel ?? '');

    Future<void> saveRel(String? value, BuildContext ctx) async {
      final clean = (value ?? '').trim();
      final updated = Person(
        id: person.id,
        familyId: person.familyId,
        fullName: person.fullName,
        firstName: person.firstName,
        middleName: person.middleName,
        lastName: person.lastName,
        nickname: person.nickname,
        gender: person.gender,
        dateOfBirth: person.dateOfBirth,
        photoPath: person.photoPath,
        phoneNumber: person.phoneNumber,
        secondaryPhones: person.secondaryPhones,
        whatsappNumber: person.whatsappNumber,
        emails: person.emails,
        address: person.address,
        village: person.village,
        city: person.city,
        district: person.district,
        state: person.state,
        pinCode: person.pinCode,
        relationshipLabel: clean.isEmpty ? null : clean,
        relationshipNotes: person.relationshipNotes,
        notes: person.notes,
        occupation: person.occupation,
        company: person.company,
        tags: person.tags,
        contactSource: person.contactSource,
        createdAt: person.createdAt,
        updatedAt: DateTime.now(),
        archivedAt: person.archivedAt,
      );
      await ref.read(peopleRepositoryProvider).updatePerson(updated);
      ref.invalidate(activePeopleListProvider);
      if (ctx.mounted) Navigator.pop(ctx);
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: semantic.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          14,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 18,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${person.fullName} — ${l10n.relationship}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: semantic.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: PeopleGroupingHelper.commonRelativeRelations
                    .map(
                      (rel) => ActionChip(
                        label: Text(rel),
                        onPressed: () => saveRel(rel, ctx),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ctrl,
                      decoration: InputDecoration(
                        labelText: l10n.relationship,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () => saveRel(ctrl.text, ctx),
                    child: Text(l10n.save),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _exportGroupPdf(String title, List<Person> list) async {
    final l10n = AppLocalizations.of(context);
    final file = await PeopleOrganizerExportService.generateOrganizerPdf(
      title: title,
      orderedPeople: list,
      l10n: l10n,
    );
    await PeopleOrganizerExportService.printOrSharePdf(file);
  }

  void _shareGroupText(String title, List<Person> list) {
    final text = PeopleOrganizerExportService.buildShareText(
      title: title,
      orderedPeople: list,
    );
    DesktopShareHelper.shareOrCopyText(text, context: context, subject: title);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final semantic = AppSemanticColors.of(context);
    final folders = ref.watch(peopleOrganizerProvider);
    final relGroups = PeopleGroupingHelper.groupByRelationship(
      widget.people,
      l10n.unassignedRelation,
    );
    final areaGroups = PeopleGroupingHelper.groupByArea(
      widget.people,
      l10n.unassignedRelation,
    );

    return Column(
      children: [
        Container(
          width: double.infinity,
          color: semantic.cardBg,
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SubPill(
                  icon: Icons.add_road_rounded,
                  label: '${l10n.roadFoldersLabel} (${folders.length})',
                  selected: _subView == 0,
                  semantic: semantic,
                  onTap: () => setState(() => _subView = 0),
                ),
                const SizedBox(width: 8),
                _SubPill(
                  icon: Icons.diversity_3_rounded,
                  label: '${l10n.relationsLabel} (${relGroups.length})',
                  selected: _subView == 1,
                  semantic: semantic,
                  onTap: () => setState(() => _subView = 1),
                ),
                const SizedBox(width: 8),
                _SubPill(
                  icon: Icons.location_city_rounded,
                  label: '${l10n.villagesLabel} (${areaGroups.length})',
                  selected: _subView == 2,
                  semantic: semantic,
                  onTap: () => setState(() => _subView = 2),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: _subView == 0
              ? _buildFoldersView(folders, l10n, semantic)
              : _subView == 1
                  ? _buildGroupedView(
                      items: [
                        for (final g in relGroups)
                          (
                            key: 'rel_${g.label}',
                            title: g.label,
                            people: g.people,
                            showAssignRel: g.isUnassigned,
                          ),
                      ],
                      l10n: l10n,
                      semantic: semantic,
                    )
                  : _buildGroupedView(
                      items: [
                        for (final g in areaGroups)
                          (
                            key: 'area_${g.area}',
                            title: g.area,
                            people: g.people,
                            showAssignRel: false,
                          ),
                      ],
                      l10n: l10n,
                      semantic: semantic,
                    ),
        ),
      ],
    );
  }

  Widget _buildFoldersView(
    List<OrganizerFolder> folders,
    AppLocalizations l10n,
    AppSemanticColors semantic,
  ) {
    final peopleById = {for (final p in widget.people) p.id: p};

    if (folders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_road_rounded,
                size: 56,
                color: semantic.primary.withValues(alpha: 0.45),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.noFoldersYet,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: semantic.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.folderNameHint,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: semantic.textSecondary),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () async {
                  final created = await showCreateOrEditOrganizerFolderDialog(
                    context: context,
                    ref: ref,
                  );
                  if (created != null && mounted) {
                    await _openAddRelativesPicker(created);
                  }
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.newFolderBtn),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      itemCount: folders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final f = folders[index];
        final resolved = f.items
            .map((item) => peopleById[item.personId])
            .whereType<Person>()
            .toList();
        final notifier = ref.read(peopleOrganizerProvider.notifier);

        return InkWell(
          onTap: () => _openFolderOrderSheet(f.id),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: semantic.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: semantic.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        f.kind == OrganizerFolderKind.road
                            ? Icons.add_road_rounded
                            : Icons.folder_outlined,
                        size: 20,
                        color: semantic.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                              color: semantic.textPrimary,
                            ),
                          ),
                          if (f.note != null && f.note!.isNotEmpty)
                            Text(
                              f.note!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: semantic.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: f.checkedCount == f.totalCount && f.totalCount > 0
                            ? semantic.milaContainer
                            : semantic.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        f.totalCount > 0
                            ? '${f.checkedCount}/${f.totalCount}'
                            : '0',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: f.checkedCount == f.totalCount &&
                                  f.totalCount > 0
                              ? semantic.mila
                              : semantic.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (resolved.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: (f.checkedCount / f.totalCount).clamp(0.0, 1.0),
                      minHeight: 5,
                      backgroundColor: semantic.cardSubtleBg,
                      color: semantic.mila,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    resolved
                        .take(4)
                        .toList()
                        .asMap()
                        .entries
                        .map((e) => '${e.key + 1}. ${e.value.fullName}')
                        .join('  →  '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: semantic.textSecondary,
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.emptyFolderHint,
                    style: TextStyle(
                      fontSize: 12,
                      color: semantic.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.person_add_outlined, size: 15),
                      label: Text(l10n.addRelativesBtn),
                      onPressed: () => _openAddRelativesPicker(f),
                    ),
                    if (resolved.isNotEmpty) ...[
                      ActionChip(
                        avatar: const Icon(Icons.reorder_rounded, size: 15),
                        label: const Text('▲/▼'),
                        onPressed: () => _openFolderOrderSheet(f.id),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                        label: Text(l10n.exportPdfShareBtn),
                        onPressed: () async {
                          final file = await PeopleOrganizerExportService
                              .generateOrganizerPdf(
                            title: f.name,
                            subtitle: f.note,
                            orderedPeople: resolved,
                            checkedIds: f.items
                                .where((i) => i.isChecked)
                                .map((i) => i.personId)
                                .toSet(),
                            stopNotes: {
                              for (final i in f.items) i.personId: i.stopNote,
                            },
                            l10n: l10n,
                          );
                          await PeopleOrganizerExportService.printOrSharePdf(
                            file,
                          );
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.share_outlined, size: 15),
                        label: Text(l10n.copyListBtn),
                        onPressed: () {
                          final txt = PeopleOrganizerExportService.buildShareText(
                            title: f.name,
                            subtitle: f.note,
                            orderedPeople: resolved,
                            checkedIds: f.items
                                .where((i) => i.isChecked)
                                .map((i) => i.personId)
                                .toSet(),
                            stopNotes: {
                              for (final i in f.items) i.personId: i.stopNote,
                            },
                          );
                          DesktopShareHelper.shareOrCopyText(txt, context: context, subject: f.name);
                        },
                      ),
                    ],
                    ActionChip(
                      avatar: const Icon(Icons.edit_outlined, size: 15),
                      label: Text(l10n.edit),
                      onPressed: () => showCreateOrEditOrganizerFolderDialog(
                        context: context,
                        ref: ref,
                        existing: f,
                      ),
                    ),
                    ActionChip(
                      avatar: Icon(
                        Icons.delete_outline,
                        size: 15,
                        color: semantic.diya,
                      ),
                      label: Text(
                        l10n.delete,
                        style: TextStyle(color: semantic.diya),
                      ),
                      onPressed: () => notifier.deleteFolder(f.id),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGroupedView({
    required List<
            ({String key, String title, List<Person> people, bool showAssignRel})>
        items,
    required AppLocalizations l10n,
    required AppSemanticColors semantic,
  }) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          l10n.noPeopleFound,
          style: TextStyle(color: semantic.textSecondary),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final group = items[idx];
        final expanded = _expandedKeys.contains(group.key);
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () => setState(() {
                  if (expanded) {
                    _expandedKeys.remove(group.key);
                  } else {
                    _expandedKeys.add(group.key);
                  }
                }),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${group.title} (${group.people.length})',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: semantic.textPrimary,
                        ),
                      ),
                    ),
                    Icon(
                      expanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      color: semantic.textSecondary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.add_road_rounded, size: 15),
                    label: Text(l10n.addGroupToFolderBtn),
                    onPressed: () =>
                        _pickFolderAndAddGroup(group.title, group.people),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.picture_as_pdf_outlined, size: 15),
                    label: Text(l10n.exportPdfShareBtn),
                    onPressed: () =>
                        _exportGroupPdf(group.title, group.people),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.share_outlined, size: 15),
                    label: Text(l10n.copyListBtn),
                    onPressed: () =>
                        _shareGroupText(group.title, group.people),
                  ),
                ],
              ),
              if (expanded) ...[
                const SizedBox(height: 10),
                for (final p in group.people) ...[
                  const Divider(height: 10),
                  InkWell(
                    onTap: () => widget.onOpenPersonDetail(p.id),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.fullName,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: semantic.textPrimary,
                                  ),
                                ),
                                if (PeopleGroupingHelper.areaLabelOf(p) != null ||
                                    (p.phoneNumber?.isNotEmpty ?? false))
                                  Text(
                                    [
                                      if (PeopleGroupingHelper.areaLabelOf(p) !=
                                          null)
                                        PeopleGroupingHelper.areaLabelOf(p)!,
                                      if (p.phoneNumber?.isNotEmpty ?? false)
                                        p.phoneNumber!,
                                    ].join(' • '),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: semantic.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (group.showAssignRel || _subView == 1)
                            TextButton(
                              onPressed: () => _showAssignRelationSheet(p),
                              child: Text(
                                p.relationshipLabel?.isNotEmpty == true
                                    ? p.relationshipLabel!
                                    : l10n.assignRelationBtn,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          if (p.phoneNumber?.isNotEmpty ?? false)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _callPhone(p.phoneNumber),
                              icon: Icon(
                                Icons.call_outlined,
                                size: 18,
                                color: semantic.primary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _FolderStopsSheet extends ConsumerWidget {
  final String folderId;
  final List<Person> allPeople;
  final ValueChanged<OrganizerFolder> onAddRelatives;
  final ValueChanged<String> onOpenPerson;
  final ValueChanged<String?> onCallPhone;

  const _FolderStopsSheet({
    required this.folderId,
    required this.allPeople,
    required this.onAddRelatives,
    required this.onOpenPerson,
    required this.onCallPhone,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final semantic = AppSemanticColors.of(context);
    final folders = ref.watch(peopleOrganizerProvider);
    final folder = folders.where((f) => f.id == folderId).firstOrNull;
    if (folder == null) {
      return const SizedBox.shrink();
    }

    final notifier = ref.read(peopleOrganizerProvider.notifier);
    final peopleById = {for (final p in allPeople) p.id: p};
    final visibleItems = folder.items
        .where((item) => peopleById.containsKey(item.personId))
        .toList();

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.88,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: semantic.cardBorder,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        folder.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: semantic.textPrimary,
                        ),
                      ),
                      Text(
                        '${folder.checkedCount}/${visibleItems.length} ✓',
                        style: TextStyle(
                          fontSize: 12,
                          color: semantic.mila,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (folder.checkedCount > 0)
                  IconButton(
                    tooltip: l10n.resetTicksBtn,
                    onPressed: () => notifier.resetAllChecked(folder.id),
                    icon: const Icon(Icons.restart_alt_rounded),
                  ),
                FilledButton.tonalIcon(
                  onPressed: () => onAddRelatives(folder),
                  icon: const Icon(Icons.person_add_outlined, size: 17),
                  label: Text(l10n.addRelativesBtn),
                ),
              ],
            ),
          ),
          Expanded(
            child: visibleItems.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        l10n.emptyFolderHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: semantic.textSecondary),
                      ),
                    ),
                  )
                : Material(
                    type: MaterialType.transparency,
                    child: ReorderableListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                      itemCount: visibleItems.length,
                      onReorder: (oldIndex, newIndex) =>
                          notifier.moveItem(folder.id, oldIndex, newIndex),
                      itemBuilder: (_, idx) {
                        final item = visibleItems[idx];
                        final person = peopleById[item.personId]!;
                        final area = PeopleGroupingHelper.areaLabelOf(person);
                        return Container(
                          key: ValueKey('stop_${folder.id}_${item.personId}'),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
                          decoration: BoxDecoration(
                            color: item.isChecked
                                ? semantic.milaContainer.withValues(alpha: 0.45)
                                : semantic.cardSubtleBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: item.isChecked
                                  ? semantic.milaBorder
                                  : semantic.cardBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => notifier.toggleItemChecked(
                                  folder.id,
                                  item.personId,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    item.isChecked
                                        ? Icons.check_circle_rounded
                                        : Icons.radio_button_unchecked_rounded,
                                    color: item.isChecked
                                        ? semantic.mila
                                        : semantic.textSecondary,
                                    size: 21,
                                  ),
                                ),
                              ),
                              Container(
                                width: 22,
                                height: 22,
                                alignment: Alignment.center,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: semantic.primary.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  '${idx + 1}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: semantic.primary,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    Navigator.pop(context);
                                    onOpenPerson(person.id);
                                  },
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        person.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          decoration: item.isChecked
                                              ? TextDecoration.lineThrough
                                              : null,
                                          color: semantic.textPrimary,
                                        ),
                                      ),
                                      if (area != null ||
                                          (person.relationshipLabel?.isNotEmpty ??
                                              false))
                                        Text(
                                          [
                                            if (person.relationshipLabel
                                                    ?.isNotEmpty ??
                                                false)
                                              person.relationshipLabel!,
                                            if (area != null) area,
                                          ].join(' • '),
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
                              ),
                              if (person.phoneNumber?.isNotEmpty ?? false)
                                InkWell(
                                  onTap: () => onCallPhone(person.phoneNumber),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Padding(
                                    padding: const EdgeInsets.all(5),
                                    child: Icon(
                                      Icons.call_outlined,
                                      size: 17,
                                      color: semantic.primary,
                                    ),
                                  ),
                                ),
                              InkWell(
                                onTap: idx > 0
                                    ? () => notifier.moveUp(folder.id, idx)
                                    : null,
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: Icon(
                                    Icons.arrow_upward_rounded,
                                    size: 18,
                                    color: idx > 0
                                        ? semantic.textPrimary
                                        : semantic.textSecondary
                                            .withValues(alpha: 0.3),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: idx < visibleItems.length - 1
                                    ? () => notifier.moveDown(folder.id, idx)
                                    : null,
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: Icon(
                                    Icons.arrow_downward_rounded,
                                    size: 18,
                                    color: idx < visibleItems.length - 1
                                        ? semantic.textPrimary
                                        : semantic.textSecondary
                                            .withValues(alpha: 0.3),
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: () => notifier.removePersonFromFolder(
                                  folder.id,
                                  item.personId,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 17,
                                    color: semantic.diya,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SubPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _SubPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? semantic.primary.withValues(alpha: 0.14)
              : semantic.cardSubtleBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? semantic.primary : semantic.cardBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? semantic.primary : semantic.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? semantic.primary : semantic.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
