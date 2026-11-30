import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables/reminders_table.dart';

part 'reminders_dao.g.dart';

/// DAO for Reminders table
@DriftAccessor(tables: [Reminders])
class RemindersDao extends DatabaseAccessor<AppDatabase> with _$RemindersDaoMixin {
  RemindersDao(super.db);

  /// Get reminder by ID
  Future<ReminderRow?> getReminderById(String id) {
    return (select(reminders)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  ReminderRow _mapReminderRow(Map<String, dynamic> d) {
    final compRaw = d['is_completed'];
    final isComp = compRaw == true || (compRaw is num && compRaw.toInt() == 1);
    return ReminderRow(
      id: d['id'] as String,
      entryId: d['entry_id'] as String?,
      reminderDate: (d['reminder_date'] as String?) ?? '',
      title: (d['title'] as String?) ?? '',
      notes: d['notes'] as String?,
      isCompleted: isComp,
      createdAt: (d['created_at'] as String?) ?? '',
      updatedAt: (d['updated_at'] as String?) ?? '',
    );
  }

  /// Get pending active reminders on or before date
  Future<List<ReminderRow>> getPendingReminders(String beforeDateIso) async {
    try {
      final rows = await customSelect(
        '''
        SELECT * FROM reminders
        WHERE reminder_date <= ?
          AND is_completed = 0
          AND (archived_at IS NULL OR archived_at = '')
        ORDER BY reminder_date ASC
        ''',
        variables: [Variable.withString(beforeDateIso)],
        readsFrom: {reminders},
      ).get();
      return rows.map((r) => _mapReminderRow(r.data)).toList();
    } catch (_) {
      return (select(reminders)
            ..where((t) =>
                t.reminderDate.isSmallerOrEqualValue(beforeDateIso) & t.isCompleted.equals(false))
            ..orderBy([(t) => OrderingTerm.asc(t.reminderDate)]))
          .get();
    }
  }

  /// Watch all active (non-archived) reminders
  Stream<List<ReminderRow>> watchAllReminders() {
    return customSelect(
      '''
      SELECT * FROM reminders
      WHERE (archived_at IS NULL OR archived_at = '')
      ORDER BY reminder_date ASC
      ''',
      readsFrom: {reminders},
    ).watch().map((rows) => rows.map((r) => _mapReminderRow(r.data)).toList());
  }

  /// Watch all archived reminders along with their deletion timestamps
  Stream<List<({ReminderRow row, DateTime? archivedAt})>> watchArchivedReminders() {
    return customSelect(
      '''
      SELECT * FROM reminders
      WHERE archived_at IS NOT NULL AND archived_at != ''
      ORDER BY archived_at DESC
      ''',
      readsFrom: {reminders},
    ).watch().map(
          (rows) => rows
              .map(
                (r) => (
                  row: _mapReminderRow(r.data),
                  archivedAt: DateTime.tryParse(r.data['archived_at']?.toString() ?? ''),
                ),
              )
              .toList(),
        );
  }

  /// Insert reminder
  Future<int> insertReminder(RemindersCompanion reminder) {
    return into(reminders).insert(reminder);
  }

  /// Mark reminder as completed
  Future<int> markCompleted(String id, bool completed) {
    return (update(reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        isCompleted: Value(completed),
        updatedAt: Value(DateTime.now().toIso8601String()),
      ),
    );
  }

  /// Update existing reminder title, date, optional notes & linked entry
  Future<int> updateReminder({
    required String id,
    required String title,
    required String reminderDate,
    String? notes,
    String? entryId,
  }) {
    return (update(reminders)..where((t) => t.id.equals(id))).write(
      RemindersCompanion(
        title: Value(title),
        reminderDate: Value(reminderDate),
        notes: Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
        entryId: Value(entryId?.trim().isEmpty == true ? null : entryId?.trim()),
        updatedAt: Value(DateTime.now().toIso8601String()),
      ),
    );
  }

  /// Soft-archive a reminder so it can be recovered from Archive
  Future<int> archiveReminder(String id) async {
    final nowIso = DateTime.now().toIso8601String();
    try {
      return await customUpdate(
        'UPDATE reminders SET archived_at = ?, updated_at = ? WHERE id = ?',
        variables: [
          Variable.withString(nowIso),
          Variable.withString(nowIso),
          Variable.withString(id),
        ],
        updates: {reminders},
      );
    } catch (_) {
      return permanentlyDeleteReminder(id);
    }
  }

  /// Restore a soft-archived reminder
  Future<int> restoreReminder(String id) {
    return customUpdate(
      'UPDATE reminders SET archived_at = NULL, updated_at = ? WHERE id = ?',
      variables: [
        Variable.withString(DateTime.now().toIso8601String()),
        Variable.withString(id),
      ],
      updates: {reminders},
    );
  }

  /// Permanently delete reminder from Archive
  Future<int> permanentlyDeleteReminder(String id) {
    return (delete(reminders)..where((t) => t.id.equals(id))).go();
  }

  /// Default delete redirects to soft-archive so deleted reminders are recoverable
  Future<int> deleteReminder(String id) => archiveReminder(id);
}
