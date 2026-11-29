import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/families_table.dart';
import '../tables/people_table.dart';

part 'families_dao.g.dart';

/// DAO for Families table
@DriftAccessor(tables: [Families, People])
class FamiliesDao extends DatabaseAccessor<AppDatabase> with _$FamiliesDaoMixin {
  FamiliesDao(super.db);

  /// Get family by unique ID
  Future<FamilyRow?> getFamilyById(String id) {
    return (select(families)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  /// Get all active (non-archived) families
  Future<List<FamilyRow>> getAllActiveFamilies() {
    return (select(families)
          ..where((t) => t.archivedAt.isNull() | t.archivedAt.equals(''))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  /// Watch all active families stream
  Stream<List<FamilyRow>> watchActiveFamilies() {
    return (select(families)
          ..where((t) => t.archivedAt.isNull() | t.archivedAt.equals(''))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .watch();
  }

  /// Search families by name
  Future<List<FamilyRow>> searchFamilies(String query) {
    final pattern = '%$query%';
    return (select(families)
          ..where((t) =>
              t.name.like(pattern) &
              (t.archivedAt.isNull() | t.archivedAt.equals('')))
          ..orderBy([(t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  /// Insert new family
  Future<int> insertFamily(FamiliesCompanion entry) {
    return into(families).insert(entry);
  }

  /// Update existing family in place without modifying created_at or archived_at
  Future<int> updateFamilyFields({
    required String id,
    required String name,
    String? description,
    String? notes,
  }) {
    final cleanDesc = description?.trim();
    final cleanNotes = notes?.trim();
    return (update(families)..where((t) => t.id.equals(id))).write(
      FamiliesCompanion(
        name: Value(name.trim()),
        description: Value(cleanDesc != null && cleanDesc.isNotEmpty ? cleanDesc : null),
        notes: Value(cleanNotes != null && cleanNotes.isNotEmpty ? cleanNotes : null),
        updatedAt: Value(DateTime.now().toIso8601String()),
      ),
    );
  }

  /// Update existing family via companion
  Future<bool> updateFamily(FamiliesCompanion entry) {
    return update(families).replace(entry);
  }

  /// Soft archive a family and unlink active relatives cleanly in one transaction.
  Future<int> archiveFamily(String id) {
    final nowIso = DateTime.now().toIso8601String();
    return transaction(() async {
      await customUpdate(
        'UPDATE people SET family_id = NULL, updated_at = ? WHERE family_id = ?',
        variables: [
          Variable.withString(nowIso),
          Variable.withString(id),
        ],
        updates: {people},
      );
      return (update(families)..where((t) => t.id.equals(id))).write(
        FamiliesCompanion(
          archivedAt: Value(nowIso),
          updatedAt: Value(nowIso),
        ),
      );
    });
  }

  /// Watch all archived families stream
  Stream<List<FamilyRow>> watchArchivedFamilies() {
    return (select(families)
          ..where((t) => t.archivedAt.isNotNull() & t.archivedAt.isNotValue(''))
          ..orderBy([(t) => OrderingTerm.desc(t.archivedAt)]))
        .watch();
  }

  /// Restore an archived family back into active list
  Future<int> restoreFamily(String id) {
    return (update(families)..where((t) => t.id.equals(id))).write(
      FamiliesCompanion(
        archivedAt: const Value(null),
        updatedAt: Value(DateTime.now().toIso8601String()),
      ),
    );
  }

  /// Permanently delete an archived family row safely (unlinks any remaining people refs)
  Future<void> permanentlyDeleteFamily(String id) async {
    await transaction(() async {
      await customUpdate(
        'UPDATE people SET family_id = NULL WHERE family_id = ?',
        variables: [Variable.withString(id)],
        updates: {people},
      );
      await (delete(families)..where((t) => t.id.equals(id))).go();
    });
  }

  /// Count number of people belonging to this family
  Future<int> countPeopleInFamily(String familyId) async {
    final count = people.id.count();
    final row = await (selectOnly(people)
          ..addColumns([count])
          ..where(people.familyId.equals(familyId) &
              (people.archivedAt.isNull() | people.archivedAt.equals(''))))
        .getSingleOrNull();
    return row?.read(count) ?? 0;
  }
}
