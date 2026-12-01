import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';

enum OrganizerFolderKind { road, custom }

class OrganizerFolderItem {
  final String personId;
  final bool isChecked;
  final String? stopNote;

  const OrganizerFolderItem({
    required this.personId,
    this.isChecked = false,
    this.stopNote,
  });

  OrganizerFolderItem copyWith({
    String? personId,
    bool? isChecked,
    String? stopNote,
    bool clearNote = false,
  }) {
    return OrganizerFolderItem(
      personId: personId ?? this.personId,
      isChecked: isChecked ?? this.isChecked,
      stopNote: clearNote ? null : (stopNote ?? this.stopNote),
    );
  }

  Map<String, dynamic> toJson() => {
        'personId': personId,
        'isChecked': isChecked,
        if (stopNote != null && stopNote!.isNotEmpty) 'stopNote': stopNote,
      };

  factory OrganizerFolderItem.fromJson(Map<String, dynamic> json) {
    return OrganizerFolderItem(
      personId: json['personId']?.toString() ?? '',
      isChecked: json['isChecked'] == true,
      stopNote: json['stopNote']?.toString(),
    );
  }
}

class OrganizerFolder {
  final String id;
  final String name;
  final OrganizerFolderKind kind;
  final String? note;
  final List<OrganizerFolderItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;

  const OrganizerFolder({
    required this.id,
    required this.name,
    this.kind = OrganizerFolderKind.road,
    this.note,
    this.items = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  int get totalCount => items.length;
  int get checkedCount => items.where((i) => i.isChecked).length;

  bool containsPerson(String personId) =>
      items.any((i) => i.personId == personId);

  OrganizerFolder copyWith({
    String? id,
    String? name,
    OrganizerFolderKind? kind,
    String? note,
    bool clearNote = false,
    List<OrganizerFolderItem>? items,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return OrganizerFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      note: clearNote ? null : (note ?? this.note),
      items: items ?? this.items,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'kind': kind.name,
        if (note != null && note!.isNotEmpty) 'note': note,
        'items': items.map((i) => i.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory OrganizerFolder.fromJson(Map<String, dynamic> json) {
    final kindRaw = json['kind']?.toString();
    final kind = kindRaw == OrganizerFolderKind.custom.name
        ? OrganizerFolderKind.custom
        : OrganizerFolderKind.road;
    final itemsRaw = (json['items'] as List?) ?? const [];
    final items = itemsRaw
        .whereType<Map>()
        .map((m) => OrganizerFolderItem.fromJson(Map<String, dynamic>.from(m)))
        .where((i) => i.personId.isNotEmpty)
        .toList();
    return OrganizerFolder(
      id: json['id']?.toString() ?? const Uuid().v4(),
      name: json['name']?.toString() ?? '',
      kind: kind,
      note: json['note']?.toString(),
      items: items,
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class PeopleOrganizerNotifier extends StateNotifier<List<OrganizerFolder>> {
  final Ref _ref;
  static const String settingsKey = 'people_organizer_folders_json';
  static const _uuid = Uuid();

  PeopleOrganizerNotifier(this._ref) : super(const []) {
    load();
  }

  Future<void> load() async {
    try {
      final raw =
          await _ref.read(settingsRepositoryProvider).getSetting(settingsKey);
      if (raw == null || raw.trim().isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        state = decoded
            .whereType<Map>()
            .map((m) => OrganizerFolder.fromJson(Map<String, dynamic>.from(m)))
            .where((f) => f.name.isNotEmpty)
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final encoded = jsonEncode(state.map((f) => f.toJson()).toList());
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(settingsKey, encoded);
    } catch (_) {}
  }

  Future<OrganizerFolder> createFolder({
    required String name,
    OrganizerFolderKind kind = OrganizerFolderKind.road,
    String? note,
    List<String> initialPersonIds = const [],
  }) async {
    final now = DateTime.now();
    final folder = OrganizerFolder(
      id: _uuid.v4(),
      name: name.trim(),
      kind: kind,
      note: note?.trim().isNotEmpty == true ? note!.trim() : null,
      items: initialPersonIds
          .toSet()
          .map((pid) => OrganizerFolderItem(personId: pid))
          .toList(),
      createdAt: now,
      updatedAt: now,
    );
    state = [...state, folder];
    await _persist();
    return folder;
  }

  Future<void> updateFolder({
    required String id,
    required String name,
    required OrganizerFolderKind kind,
    String? note,
  }) async {
    final cleanNote = note?.trim();
    state = [
      for (final f in state)
        if (f.id == id)
          f.copyWith(
            name: name.trim(),
            kind: kind,
            note: cleanNote,
            clearNote: cleanNote == null || cleanNote.isEmpty,
            updatedAt: DateTime.now(),
          )
        else
          f,
    ];
    await _persist();
  }

  Future<void> deleteFolder(String id) async {
    state = state.where((f) => f.id != id).toList();
    await _persist();
  }

  Future<void> setFolderMembers(
    String folderId,
    List<String> selectedPersonIds,
  ) async {
    final selectedSet = selectedPersonIds.toSet();
    state = [
      for (final f in state)
        if (f.id == folderId)
          () {
            final existingById = {for (final i in f.items) i.personId: i};
            // Keep existing items in their saved stop order if still selected
            final kept = f.items
                .where((i) => selectedSet.contains(i.personId))
                .toList();
            final keptIds = kept.map((i) => i.personId).toSet();
            // Append newly added items at the end in picked order
            final added = selectedPersonIds
                .where((pid) => !keptIds.contains(pid))
                .map((pid) => existingById[pid] ?? OrganizerFolderItem(personId: pid));
            return f.copyWith(
              items: [...kept, ...added],
              updatedAt: DateTime.now(),
            );
          }()
        else
          f,
    ];
    await _persist();
  }

  Future<void> addPeopleToFolder(String folderId, List<String> personIds) async {
    state = [
      for (final f in state)
        if (f.id == folderId)
          () {
            final existing = f.items.map((i) => i.personId).toSet();
            final toAdd = personIds
                .where((pid) => !existing.contains(pid))
                .map((pid) => OrganizerFolderItem(personId: pid));
            if (toAdd.isEmpty) return f;
            return f.copyWith(
              items: [...f.items, ...toAdd],
              updatedAt: DateTime.now(),
            );
          }()
        else
          f,
    ];
    await _persist();
  }

  Future<void> removePersonFromFolder(String folderId, String personId) async {
    state = [
      for (final f in state)
        if (f.id == folderId)
          f.copyWith(
            items: f.items.where((i) => i.personId != personId).toList(),
            updatedAt: DateTime.now(),
          )
        else
          f,
    ];
    await _persist();
  }

  /// Reorders an item within a folder using ReorderableListView semantics.
  Future<void> moveItem(String folderId, int oldIndex, int newIndex) async {
    state = [
      for (final f in state)
        if (f.id == folderId)
          () {
            if (oldIndex < 0 || oldIndex >= f.items.length) return f;
            var target = newIndex;
            if (oldIndex < target) target -= 1;
            if (target < 0 || target >= f.items.length) return f;
            final list = List<OrganizerFolderItem>.from(f.items);
            final moved = list.removeAt(oldIndex);
            list.insert(target, moved);
            return f.copyWith(items: list, updatedAt: DateTime.now());
          }()
        else
          f,
    ];
    await _persist();
  }

  Future<void> moveUp(String folderId, int index) async {
    if (index <= 0) return;
    await moveItem(folderId, index, index - 1);
  }

  Future<void> moveDown(String folderId, int index) async {
    final folder = state.where((f) => f.id == folderId).firstOrNull;
    if (folder == null || index < 0 || index >= folder.items.length - 1) return;
    // With ReorderableListView convention: newIndex after current takes oldIndex < newIndex (+2)
    await moveItem(folderId, index, index + 2);
  }

  Future<void> toggleItemChecked(String folderId, String personId) async {
    state = [
      for (final f in state)
        if (f.id == folderId)
          f.copyWith(
            items: [
              for (final i in f.items)
                if (i.personId == personId)
                  i.copyWith(isChecked: !i.isChecked)
                else
                  i,
            ],
            updatedAt: DateTime.now(),
          )
        else
          f,
    ];
    await _persist();
  }

  Future<void> resetAllChecked(String folderId) async {
    state = [
      for (final f in state)
        if (f.id == folderId)
          f.copyWith(
            items: [for (final i in f.items) i.copyWith(isChecked: false)],
            updatedAt: DateTime.now(),
          )
        else
          f,
    ];
    await _persist();
  }

  Future<void> updateStopNote(
    String folderId,
    String personId,
    String? stopNote,
  ) async {
    final clean = stopNote?.trim();
    state = [
      for (final f in state)
        if (f.id == folderId)
          f.copyWith(
            items: [
              for (final i in f.items)
                if (i.personId == personId)
                  i.copyWith(
                    stopNote: clean,
                    clearNote: clean == null || clean.isEmpty,
                  )
                else
                  i,
            ],
            updatedAt: DateTime.now(),
          )
        else
          f,
    ];
    await _persist();
  }
}

final peopleOrganizerProvider =
    StateNotifierProvider<PeopleOrganizerNotifier, List<OrganizerFolder>>((ref) {
  return PeopleOrganizerNotifier(ref);
});

/// Grouping utilities for Relationships & Villages/Areas.
class PeopleGroupingHelper {
  PeopleGroupingHelper._();

  static const List<String> commonRelativeRelations = [
    'मामा',
    'मामी',
    'बुआ',
    'फूफा',
    'चाचा',
    'चाची',
    'ताऊ',
    'ताई',
    'मौसा',
    'मौसी',
    'बहनोई',
    'साला',
    'समधी',
    'नाना / नानी',
    'मित्र',
    'पड़ोसी',
    'रिश्तेदार',
  ];

  static String? areaLabelOf(Person p) {
    final candidates = [p.village, p.city, p.district, p.address];
    for (final c in candidates) {
      if (c != null && c.trim().isNotEmpty) return c.trim();
    }
    return null;
  }

  static List<({String label, bool isUnassigned, List<Person> people})>
      groupByRelationship(List<Person> people, String unassignedLabel) {
    final map = <String, List<Person>>{};
    final displayLabels = <String, String>{};
    final unassigned = <Person>[];

    for (final p in people) {
      final raw = (p.relationshipLabel ?? '').trim();
      if (raw.isEmpty) {
        unassigned.add(p);
        continue;
      }
      final key = raw.toLowerCase();
      displayLabels.putIfAbsent(key, () => raw);
      map.putIfAbsent(key, () => []).add(p);
    }

    final keys = map.keys.toList()
      ..sort((a, b) => map[b]!.length.compareTo(map[a]!.length));

    final result = <({String label, bool isUnassigned, List<Person> people})>[
      for (final k in keys)
        (
          label: displayLabels[k]!,
          isUnassigned: false,
          people: map[k]!..sort((a, b) => a.fullName.compareTo(b.fullName)),
        ),
    ];

    if (unassigned.isNotEmpty) {
      unassigned.sort((a, b) => a.fullName.compareTo(b.fullName));
      result.add((label: unassignedLabel, isUnassigned: true, people: unassigned));
    }
    return result;
  }

  static List<({String area, bool isUnassigned, List<Person> people})>
      groupByArea(List<Person> people, String unassignedLabel) {
    final map = <String, List<Person>>{};
    final displayLabels = <String, String>{};
    final unassigned = <Person>[];

    for (final p in people) {
      final area = areaLabelOf(p);
      if (area == null) {
        unassigned.add(p);
        continue;
      }
      final key = area.toLowerCase();
      displayLabels.putIfAbsent(key, () => area);
      map.putIfAbsent(key, () => []).add(p);
    }

    final keys = map.keys.toList()
      ..sort((a, b) => map[b]!.length.compareTo(map[a]!.length));

    final result = <({String area, bool isUnassigned, List<Person> people})>[
      for (final k in keys)
        (
          area: displayLabels[k]!,
          isUnassigned: false,
          people: map[k]!..sort((a, b) => a.fullName.compareTo(b.fullName)),
        ),
    ];

    if (unassigned.isNotEmpty) {
      unassigned.sort((a, b) => a.fullName.compareTo(b.fullName));
      result.add((area: unassignedLabel, isUnassigned: true, people: unassigned));
    }
    return result;
  }
}

/// Generates clean shareable text & A4 PDF stop sheets for routes / relation groups.
class PeopleOrganizerExportService {
  PeopleOrganizerExportService._();

  static String buildShareText({
    required String title,
    String? subtitle,
    required List<Person> orderedPeople,
    Set<String> checkedIds = const {},
    Map<String, String?> stopNotes = const {},
  }) {
    final buf = StringBuffer();
    buf.writeln('📍 $title (${orderedPeople.length})');
    if (subtitle != null && subtitle.trim().isNotEmpty) {
      buf.writeln(subtitle.trim());
    }
    buf.writeln('');
    for (int i = 0; i < orderedPeople.length; i++) {
      final p = orderedPeople[i];
      final done = checkedIds.contains(p.id) ? '✓ ' : '';
      final area = PeopleGroupingHelper.areaLabelOf(p);
      final meta = [
        if (p.relationshipLabel?.trim().isNotEmpty == true)
          p.relationshipLabel!.trim(),
        if (area != null) area,
        if (p.phoneNumber?.trim().isNotEmpty == true) p.phoneNumber!.trim(),
        if (stopNotes[p.id]?.trim().isNotEmpty == true) stopNotes[p.id]!.trim(),
      ].join(' • ');
      buf.writeln('${i + 1}. $done${p.fullName}${meta.isNotEmpty ? ' — $meta' : ''}');
    }
    return buf.toString().trim();
  }

  static Future<({pw.Font regular, pw.Font bold})> _loadFonts() async {
    try {
      final reg =
          await rootBundle.load('assets/fonts/NotoSansDevanagari-Regular.ttf');
      final bold =
          await rootBundle.load('assets/fonts/NotoSansDevanagari-Bold.ttf');
      return (regular: pw.Font.ttf(reg), bold: pw.Font.ttf(bold));
    } catch (_) {
      try {
        return (
          regular: await PdfGoogleFonts.notoSansDevanagariRegular(),
          bold: await PdfGoogleFonts.notoSansDevanagariBold(),
        );
      } catch (_) {
        return (regular: pw.Font.helvetica(), bold: pw.Font.helveticaBold());
      }
    }
  }

  static Future<File> generateOrganizerPdf({
    required String title,
    String? subtitle,
    required List<Person> orderedPeople,
    Set<String> checkedIds = const {},
    Map<String, String?> stopNotes = const {},
    required AppLocalizations l10n,
  }) async {
    final pdf = pw.Document();
    final fonts = await _loadFonts();
    final font = fonts.regular;
    final boldFont = fonts.bold;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  '${l10n.appName} — $title',
                  style: pw.TextStyle(
                    font: boldFont,
                    fontSize: 16,
                    color: PdfColor.fromHex('#1F3352'),
                  ),
                ),
                pw.Text(
                  AppDateUtils.getTodayIsoString(),
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 10,
                    color: PdfColor.fromHex('#64748B'),
                  ),
                ),
              ],
            ),
            if (subtitle != null && subtitle.trim().isNotEmpty)
              pw.Text(
                subtitle.trim(),
                style: pw.TextStyle(
                  font: font,
                  fontSize: 10.5,
                  color: PdfColor.fromHex('#475569'),
                ),
              ),
            pw.SizedBox(height: 8),
            pw.Divider(color: PdfColor.fromHex('#CBD5E1'), thickness: 0.8),
            pw.SizedBox(height: 6),
          ],
        ),
        build: (ctx) => [
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              font: boldFont,
              fontSize: 10,
              color: PdfColors.white,
            ),
            headerDecoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#1F3352'),
            ),
            cellStyle: pw.TextStyle(font: font, fontSize: 10),
            cellAlignment: pw.Alignment.centerLeft,
            headers: [
              '#',
              l10n.personFullName.replaceAll('*', '').trim(),
              l10n.relationship,
              l10n.villageCity,
              l10n.phoneNumber,
              '✓',
            ],
            data: [
              for (int i = 0; i < orderedPeople.length; i++)
                [
                  '${i + 1}',
                  orderedPeople[i].fullName,
                  orderedPeople[i].relationshipLabel ?? '-',
                  [
                    PeopleGroupingHelper.areaLabelOf(orderedPeople[i]) ?? '-',
                    if (stopNotes[orderedPeople[i].id]?.trim().isNotEmpty == true)
                      '(${stopNotes[orderedPeople[i].id]!.trim()})',
                  ].join(' '),
                  orderedPeople[i].phoneNumber ?? '-',
                  checkedIds.contains(orderedPeople[i].id) ? '✓' : '☐',
                ],
            ],
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final safeName =
        title.replaceAll(RegExp(r'[^a-zA-Z0-9\u0900-\u097F_-]+'), '_');
    final file = File('${dir.path}/route_$safeName.pdf');
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  static Future<void> printOrSharePdf(File file) async {
    final bytes = await file.readAsBytes();
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
