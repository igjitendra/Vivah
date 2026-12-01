import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';
import '../../../data/database/app_database.dart';
import '../../../data/database/migrations/schema_migrations.dart';

/// Schema-aware offline delta & snapshot sync repository for multi-device LAN/Hotspot pairing.
/// Uses Last-Write-Wins by `updated_at` in strict foreign-key insertion order so
/// concurrent entries across multiple phones & computers merge without collisions or data loss.
class SyncRepository {
  final AppDatabase _db;

  SyncRepository(this._db);

  static const List<String> _orderedTables = [
    'families',
    'people',
    'person_phones',
    'person_emails',
    'events',
    'event_functions',
    'event_tasks',
    'event_guests',
    'event_budget_categories',
    'event_budget_expenses',
    'event_expense_payments',
    'event_fund_arrangements',
    'event_fund_repayments',
    'entries',
    'entry_items',
    'reminders',
  ];

  static const Set<String> _tablesWithUpdatedAt = {
    'families',
    'people',
    'events',
    'event_functions',
    'event_tasks',
    'event_guests',
    'event_budget_expenses',
    'event_fund_arrangements',
    'entries',
    'entry_items',
    'reminders',
  };

  Future<Map<String, dynamic>?> _exportAppSetting(
    String key,
    String? sinceIso,
  ) async {
    try {
      final rows = await _db.customSelect(
        'SELECT value, updated_at FROM app_settings WHERE key = ?',
        variables: [Variable.withString(key)],
      ).get();
      if (rows.isNotEmpty) {
        final val = rows.first.data['value']?.toString() ?? '';
        final upd = rows.first.data['updated_at']?.toString() ?? '';
        if (val.isNotEmpty && (sinceIso == null || upd.compareTo(sinceIso) >= 0)) {
          return {'value': val, 'updated_at': upd};
        }
      }
    } catch (_) {}
    return null;
  }

  Future<bool> _upsertAppSettingLww(String key, dynamic rawSetting) async {
    if (rawSetting is! Map) return false;
    final val = rawSetting['value']?.toString() ?? '';
    final incUpd = rawSetting['updated_at']?.toString() ?? '';
    if (val.isEmpty) return false;

    final curRows = await _db.customSelect(
      'SELECT value, updated_at FROM app_settings WHERE key = ?',
      variables: [Variable.withString(key)],
    ).get();
    final curUpd = curRows.isNotEmpty
        ? (curRows.first.data['updated_at']?.toString() ?? '')
        : '';
    if (curRows.isNotEmpty && incUpd.compareTo(curUpd) <= 0) return false;

    await _db.customInsert(
      '''
      INSERT INTO app_settings (key, value, updated_at)
      VALUES (?, ?, ?)
      ON CONFLICT(key) DO UPDATE SET value = excluded.value, updated_at = excluded.updated_at
      ''',
      variables: [
        Variable.withString(key),
        Variable.withString(val),
        Variable.withString(incUpd.isNotEmpty ? incUpd : DateTime.now().toIso8601String()),
      ],
    );
    return true;
  }

  Future<Set<String>> _getColumns(String table) async {
    try {
      final info = await _db.customSelect('PRAGMA table_info($table)').get();
      return info
          .map((r) => r.data['name']?.toString() ?? '')
          .where((n) => n.isNotEmpty)
          .toSet();
    } catch (_) {
      return const {};
    }
  }

  /// Exports either full state (`sinceIso == null`) or incremental deltas (`updated_at >= sinceIso`).
  Future<Map<String, dynamic>> exportPayload({
    String? sinceIso,
    required String sourceDeviceId,
  }) async {
    final tablesData = <String, List<Map<String, dynamic>>>{};

    for (final table in _orderedTables) {
      try {
        final cols = await _getColumns(table);
        if (cols.isEmpty) continue;

        final useSince = sinceIso != null &&
            sinceIso.isNotEmpty &&
            cols.contains('updated_at') &&
            _tablesWithUpdatedAt.contains(table);

        final rows = useSince
            ? await _db.customSelect(
                'SELECT * FROM $table WHERE updated_at >= ?',
                variables: [Variable.withString(sinceIso)],
              ).get()
            : await _db.customSelect('SELECT * FROM $table').get();

        if (rows.isNotEmpty) {
          tablesData[table] = rows.map((r) => Map<String, dynamic>.from(r.data)).toList();
        }
      } catch (_) {}
    }

    final familyProfileSetting =
        await _exportAppSetting('family_profile_data', sinceIso);
    final organizerFoldersSetting =
        await _exportAppSetting('people_organizer_folders_json', sinceIso);

    return {
      'schemaVersion': _db.schemaVersion,
      'sourceDeviceId': sourceDeviceId,
      'generatedAt': DateTime.now().toIso8601String(),
      'tables': tablesData,
      if (familyProfileSetting != null) 'familyProfile': familyProfileSetting,
      if (organizerFoldersSetting != null)
        'organizerFolders': organizerFoldersSetting,
    };
  }

  /// Merges incoming snapshot/delta payload into local SQLite inside a transaction.
  /// Returns the count of rows inserted or updated.
  Future<int> mergePayload(Map<String, dynamic> payload) async {
    final rawTables = payload['tables'];
    final tablesMap = rawTables is Map<String, dynamic>
        ? rawTables
        : (rawTables is Map ? Map<String, dynamic>.from(rawTables) : <String, dynamic>{});
    final familyProfileRaw = payload['familyProfile'];
    final organizerFoldersRaw = payload['organizerFolders'];

    if (tablesMap.keys.any(
      (k) => k.startsWith('event_budget_') || k.startsWith('event_fund_'),
    )) {
      await SchemaMigrations.ensureAllTablesAndColumns(_db);
    }

    int appliedCount = 0;

    await _db.transaction(() async {
      for (final table in _orderedTables) {
        final listRaw = tablesMap[table];
        if (listRaw is! List || listRaw.isEmpty) continue;

        final validCols = await _getColumns(table);
        if (validCols.isEmpty || !validCols.contains('id')) continue;

        final hasUpdatedAt = validCols.contains('updated_at');

        // Load existing updated_at map for fast Last-Write-Wins comparison
        final existingUpdated = <String, String>{};
        try {
          final existingRows = await _db.customSelect(
            hasUpdatedAt ? 'SELECT id, updated_at FROM $table' : 'SELECT id FROM $table',
          ).get();
          for (final er in existingRows) {
            final id = er.data['id']?.toString();
            if (id != null) {
              existingUpdated[id] = er.data['updated_at']?.toString() ?? '';
            }
          }
        } catch (_) {}

        for (final item in listRaw) {
          if (item is! Map) continue;
          final row = Map<String, dynamic>.from(item);
          final id = row['id']?.toString();
          if (id == null || id.isEmpty) continue;

          // Check Last-Write-Wins when row already exists locally
          final localUpdated = existingUpdated[id];
          if (localUpdated != null) {
            if (!hasUpdatedAt) {
              continue; // Non-versioned child row already exists
            }
            final incomingUpdated = row['updated_at']?.toString() ?? '';
            if (incomingUpdated.compareTo(localUpdated) <= 0) {
              continue; // Local version is newer or identical
            }
          }

          final cols = row.keys.where(validCols.contains).toList();
          if (cols.isEmpty) continue;

          final placeholders = List.filled(cols.length, '?').join(', ');
          final updates = cols
              .where((c) => c != 'id')
              .map((c) => '$c = excluded.$c')
              .join(', ');

          final sql = updates.isEmpty
              ? 'INSERT OR IGNORE INTO $table (${cols.join(', ')}) VALUES ($placeholders)'
              : 'INSERT INTO $table (${cols.join(', ')}) VALUES ($placeholders) ON CONFLICT(id) DO UPDATE SET $updates';

          final vars = cols.map((c) => _toVariable(row[c])).toList();
          try {
            await _db.customInsert(sql, variables: vars);
            appliedCount++;
          } catch (_) {
            // Skip row on constraint mismatch (e.g. missing optional parent) without aborting batch
          }
        }
      }

      if (await _upsertAppSettingLww('family_profile_data', familyProfileRaw)) {
        appliedCount++;
      }
      if (await _upsertAppSettingLww(
        'people_organizer_folders_json',
        organizerFoldersRaw,
      )) {
        appliedCount++;
      }
    });

    return appliedCount;
  }

  /// Creates an entry from the Computer Browser Desk JSON submission inside a transaction.
  Future<String> createBrowserDeskEntry({
    required String personName,
    String? village,
    String? phone,
    String? eventId,
    required String direction,
    required int amountRupees,
    String? notes,
  }) async {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final todayIso = nowIso.substring(0, 10);
    final cleanName = personName.trim();
    final cleanVillage = (village ?? '').trim();
    final cleanPhone = (phone ?? '').trim();

    // Find matching active person by name + optional village/address
    String? personId;
    final peopleRows = await _db.customSelect(
      'SELECT id, full_name, address FROM people WHERE archived_at IS NULL',
    ).get();
    for (final p in peopleRows) {
      final pName = (p.data['full_name']?.toString() ?? '').trim().toLowerCase();
      final pVil = (p.data['address']?.toString() ?? '').trim().toLowerCase();
      if (pName == cleanName.toLowerCase() &&
          (cleanVillage.isEmpty || pVil == cleanVillage.toLowerCase())) {
        personId = p.data['id']?.toString();
        break;
      }
    }

    await _db.transaction(() async {
      if (personId == null) {
        personId = const Uuid().v4();
        await _db.customInsert(
          '''
          INSERT INTO people (id, full_name, phone_number, address, created_at, updated_at)
          VALUES (?, ?, ?, ?, ?, ?)
          ''',
          variables: [
            Variable.withString(personId!),
            Variable.withString(cleanName),
            cleanPhone.isNotEmpty ? Variable.withString(cleanPhone) : const Variable<String>(null),
            cleanVillage.isNotEmpty ? Variable.withString(cleanVillage) : const Variable<String>(null),
            Variable.withString(nowIso),
            Variable.withString(nowIso),
          ],
        );
      }

      final entryId = const Uuid().v4();
      final validDir = (direction == 'given' || direction == 'diya') ? 'given' : 'received';
      final amountPaise = amountRupees * 100;

      await _db.customInsert(
        '''
        INSERT INTO entries (
          id, person_id, event_id, direction, transaction_type, status,
          amount_paise, transaction_date, notes, created_at, updated_at, recorded_at
        ) VALUES (?, ?, ?, ?, 'cash', 'recorded', ?, ?, ?, ?, ?, ?)
        ''',
        variables: [
          Variable.withString(entryId),
          Variable.withString(personId!),
          (eventId != null && eventId.trim().isNotEmpty)
              ? Variable.withString(eventId.trim())
              : const Variable<String>(null),
          Variable.withString(validDir),
          Variable.withInt(amountPaise),
          Variable.withString(todayIso),
          (notes != null && notes.trim().isNotEmpty)
              ? Variable.withString(notes.trim())
              : const Variable<String>(null),
          Variable.withString(nowIso),
          Variable.withString(nowIso),
          Variable.withString(nowIso),
        ],
      );
    });

    return personId!;
  }

  /// Returns compact recent feed & active events for the Computer Browser Desk UI.
  Future<Map<String, dynamic>> buildBrowserDeskFeed() async {
    final events = await _db.customSelect(
      'SELECT id, title, event_date FROM events WHERE archived_at IS NULL ORDER BY event_date DESC LIMIT 20',
    ).get();

    final recentEntries = await _db.customSelect('''
      SELECT e.id, e.direction, e.amount_paise, e.transaction_date, e.notes,
             p.full_name AS person_name, p.address AS person_village,
             ev.title AS event_title
      FROM entries e
      LEFT JOIN people p ON p.id = e.person_id
      LEFT JOIN events ev ON ev.id = e.event_id
      WHERE e.archived_at IS NULL AND e.status = 'recorded'
      ORDER BY e.updated_at DESC
      LIMIT 25
    ''').get();

    return {
      'events': events.map((r) => r.data).toList(),
      'recentEntries': recentEntries.map((r) => r.data).toList(),
    };
  }

  Variable<Object> _toVariable(dynamic val) {
    if (val == null) return const Variable<String>(null);
    if (val is int) return Variable.withInt(val);
    if (val is double) return Variable.withReal(val);
    if (val is bool) return Variable.withInt(val ? 1 : 0);
    return Variable.withString(val.toString());
  }
}
