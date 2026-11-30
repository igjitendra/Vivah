import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/entry_items_table.dart';

part 'entry_items_dao.g.dart';

/// DAO for EntryItems table (gifts and physical items)
@DriftAccessor(tables: [EntryItems])
class EntryItemsDao extends DatabaseAccessor<AppDatabase> with _$EntryItemsDaoMixin {
  EntryItemsDao(super.db);

  /// Get all items for an entry
  Future<List<EntryItemRow>> getItemsForEntry(String entryId) {
    return (select(entryItems)
          ..where((t) => t.entryId.equals(entryId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  /// Watch items for an entry
  Stream<List<EntryItemRow>> watchItemsForEntry(String entryId) {
    return (select(entryItems)
          ..where((t) => t.entryId.equals(entryId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  /// Insert a single item
  Future<int> insertItem(EntryItemsCompanion item) {
    return into(entryItems).insert(item);
  }

  /// Insert multiple items atomically
  Future<void> insertMultipleItems(List<EntryItemsCompanion> items) async {
    await batch((batch) {
      batch.insertAll(entryItems, items);
    });
  }

  /// Delete all items for an entry (used during entry update/replace)
  Future<int> deleteItemsForEntry(String entryId) {
    return (delete(entryItems)..where((t) => t.entryId.equals(entryId))).go();
  }

  /// Calculate total estimated value of physical gifts across all items
  Future<int> getTotalEstimatedGiftValuePaise() async {
    final sum = entryItems.estimatedValuePaise.sum();
    final row = await (selectOnly(entryItems)..addColumns([sum])).getSingleOrNull();
    return row?.read(sum)?.toInt() ?? 0;
  }

  /// Ensure extended columns exist (photo_path, weight_grams, metal_type)
  Future<void> _ensureExtendedColumns() async {
    for (final sql in [
      'ALTER TABLE entry_items ADD COLUMN photo_path TEXT;',
      'ALTER TABLE entry_items ADD COLUMN weight_grams REAL;',
      'ALTER TABLE entry_items ADD COLUMN metal_type TEXT;',
    ]) {
      try {
        await customStatement(sql);
      } catch (_) {}
    }
  }

  /// Save or clear photo_path for a gift item
  Future<void> updateItemPhotoPath(String itemId, String? photoPath) async {
    await _ensureExtendedColumns();
    await customUpdate(
      'UPDATE entry_items SET photo_path = ?, updated_at = ? WHERE id = ?',
      variables: [
        photoPath != null && photoPath.isNotEmpty
            ? Variable.withString(photoPath)
            : const Variable<String>(null),
        Variable.withString(DateTime.now().toIso8601String()),
        Variable.withString(itemId),
      ],
      updates: {entryItems},
    );
  }

  /// Save or clear gold/silver metal weight metadata for an item
  Future<void> updateItemMetalWeight(
    String itemId, {
    double? weightGrams,
    String? metalType,
  }) async {
    await _ensureExtendedColumns();
    await customUpdate(
      'UPDATE entry_items SET weight_grams = ?, metal_type = ?, updated_at = ? WHERE id = ?',
      variables: [
        weightGrams != null && weightGrams > 0
            ? Variable.withReal(weightGrams)
            : const Variable<double>(null),
        metalType != null && metalType.isNotEmpty
            ? Variable.withString(metalType)
            : const Variable<String>(null),
        Variable.withString(DateTime.now().toIso8601String()),
        Variable.withString(itemId),
      ],
      updates: {entryItems},
    );
  }

  /// Fetch extended item metadata (photoPath, weightGrams, metalType) for entries
  Future<Map<String, ({String? photoPath, double? weightGrams, String? metalType})>>
      getExtendedMetadataForEntries(List<String> entryIds) async {
    if (entryIds.isEmpty) return const {};
    await _ensureExtendedColumns();

    final result = <String, ({String? photoPath, double? weightGrams, String? metalType})>{};
    const chunkSize = 400;
    for (var i = 0; i < entryIds.length; i += chunkSize) {
      final chunk = entryIds.sublist(
        i,
        i + chunkSize > entryIds.length ? entryIds.length : i + chunkSize,
      );
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final rows = await customSelect(
        'SELECT id, photo_path, weight_grams, metal_type FROM entry_items WHERE entry_id IN ($placeholders)',
        variables: chunk.map((id) => Variable.withString(id)).toList(),
        readsFrom: {entryItems},
      ).get();
      for (final row in rows) {
        final id = row.readNullable<String>('id');
        if (id == null) continue;
        final path = row.readNullable<String>('photo_path');
        final weight = row.readNullable<double>('weight_grams');
        final metal = row.readNullable<String>('metal_type');
        if ((path != null && path.isNotEmpty) ||
            (weight != null && weight > 0) ||
            (metal != null && metal.isNotEmpty)) {
          result[id] = (
            photoPath: path != null && path.isNotEmpty ? path : null,
            weightGrams: weight != null && weight > 0 ? weight : null,
            metalType: metal != null && metal.isNotEmpty ? metal : null,
          );
        }
      }
    }
    return result;
  }

  /// Fetch map of itemId -> photoPath for a single entry
  Future<Map<String, String>> getPhotoPathsForEntry(String entryId) async {
    return getPhotoPathsForEntries([entryId]);
  }

  /// Fetch map of itemId -> photoPath across multiple entry IDs safely
  Future<Map<String, String>> getPhotoPathsForEntries(List<String> entryIds) async {
    final ext = await getExtendedMetadataForEntries(entryIds);
    return {
      for (final e in ext.entries)
        if (e.value.photoPath != null) e.key: e.value.photoPath!,
    };
  }
}
