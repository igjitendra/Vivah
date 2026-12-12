import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../app/app_providers.dart';
import '../../reminders/data/live_notification_notifier.dart';
import 'backup_service.dart';

class DesktopAutoBackupState {
  final bool enabled;
  final String? folderPath;
  final String? lastBackupIso;
  final bool isRunning;
  final String? lastError;

  const DesktopAutoBackupState({
    this.enabled = false,
    this.folderPath,
    this.lastBackupIso,
    this.isRunning = false,
    this.lastError,
  });

  bool get isConfigured =>
      enabled && folderPath != null && folderPath!.trim().isNotEmpty;

  DesktopAutoBackupState copyWith({
    bool? enabled,
    String? folderPath,
    bool clearFolder = false,
    String? lastBackupIso,
    bool? isRunning,
    String? lastError,
    bool clearError = false,
  }) {
    return DesktopAutoBackupState(
      enabled: enabled ?? this.enabled,
      folderPath: clearFolder ? null : (folderPath ?? this.folderPath),
      lastBackupIso: lastBackupIso ?? this.lastBackupIso,
      isRunning: isRunning ?? this.isRunning,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

final desktopAutoBackupProvider =
    StateNotifierProvider<DesktopAutoBackupNotifier, DesktopAutoBackupState>(
  (ref) => DesktopAutoBackupNotifier(ref),
);

/// Manages automatic periodic ZIP backups to a user-selected local/PC folder.
class DesktopAutoBackupNotifier extends StateNotifier<DesktopAutoBackupState> {
  static const String _enabledKey = 'pc_auto_backup_enabled';
  static const String _folderKey = 'pc_auto_backup_folder';
  static const String _lastIsoKey = 'pc_last_auto_backup_iso';
  static const int _maxRetainedBackups = 10;

  final Ref _ref;
  bool _loaded = false;
  bool _startupChecked = false;

  DesktopAutoBackupNotifier(this._ref) : super(const DesktopAutoBackupState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = _ref.read(settingsRepositoryProvider);
      final enabledStr = await repo.getSetting(_enabledKey);
      final folder = await repo.getSetting(_folderKey);
      final lastIso = await repo.getSetting(_lastIsoKey);

      if (!mounted) return;
      state = state.copyWith(
        enabled: enabledStr == 'true',
        folderPath: (folder != null && folder.trim().isNotEmpty) ? folder : null,
        lastBackupIso: lastIso,
      );
      _loaded = true;
    } catch (_) {
      _loaded = true;
    }
  }

  Future<String?> pickBackupFolder({String? dialogTitle}) async {
    final selected = await FilePicker.platform.getDirectoryPath(
      dialogTitle: dialogTitle ?? 'Select Auto-Backup Folder',
    );
    if (selected == null || selected.trim().isEmpty) return null;

    await setFolder(selected.trim(), autoEnable: true);
    return selected.trim();
  }

  Future<void> setFolder(String? folderPath, {bool autoEnable = true}) async {
    final repo = _ref.read(settingsRepositoryProvider);
    final trimmed = folderPath?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await repo.setSetting(_folderKey, '');
      await repo.setSetting(_enabledKey, 'false');
      if (mounted) {
        state = state.copyWith(enabled: false, clearFolder: true, clearError: true);
      }
      return;
    }

    await repo.setSetting(_folderKey, trimmed);
    final nextEnabled = autoEnable ? true : state.enabled;
    await repo.setSetting(_enabledKey, nextEnabled.toString());
    if (mounted) {
      state = state.copyWith(
        folderPath: trimmed,
        enabled: nextEnabled,
        clearError: true,
      );
    }
  }

  Future<void> setEnabled(bool value) async {
    final repo = _ref.read(settingsRepositoryProvider);
    await repo.setSetting(_enabledKey, value.toString());
    if (mounted) {
      state = state.copyWith(enabled: value, clearError: true);
    }
  }

  /// Writes a fresh `.zip` backup to the configured folder and prunes older
  /// auto-backup files past [_maxRetainedBackups]. Returns saved file path or null.
  Future<String?> runBackupNow({Directory? overrideBaseDir}) async {
    if (state.isRunning) return null;
    if (!_loaded) await _load();

    final folder = state.folderPath?.trim();
    if (folder == null || folder.isEmpty) return null;

    if (mounted) {
      state = state.copyWith(isRunning: true, clearError: true);
    }

    try {
      final dir = Directory(folder);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }

      final db = _ref.read(databaseProvider);
      final res = await BackupService(db).createZipBackup(
        overrideBaseDir: overrideBaseDir,
      );

      final now = DateTime.now();
      final stamp =
          '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
          '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final destPath = p.join(dir.path, 'vyavahaar_autobackup_$stamp.zip');
      await res.file.copy(destPath);

      await _pruneOldBackups(dir);

      final nowIso = now.toIso8601String();
      await _ref.read(settingsRepositoryProvider).setSetting(_lastIsoKey, nowIso);
      await _ref.read(notificationPrefsProvider.notifier).markBackupCompleted();

      if (mounted) {
        state = state.copyWith(
          isRunning: false,
          lastBackupIso: nowIso,
          clearError: true,
        );
      }
      return destPath;
    } catch (e) {
      if (mounted) {
        state = state.copyWith(
          isRunning: false,
          lastError: e.toString(),
        );
      }
      return null;
    }
  }

  /// Runs an automatic silent backup once per session if enabled and due (>24h).
  Future<void> maybeRunScheduledAutoBackup() async {
    if (_startupChecked) return;
    _startupChecked = true;
    if (!_loaded) await _load();
    if (!state.isConfigured) return;

    final lastIso = state.lastBackupIso;
    if (lastIso != null && lastIso.isNotEmpty) {
      final parsed = DateTime.tryParse(lastIso);
      if (parsed != null &&
          DateTime.now().difference(parsed) < const Duration(hours: 24)) {
        return;
      }
    }

    await runBackupNow();
  }

  Future<void> _pruneOldBackups(Directory dir) async {
    try {
      final files = await dir
          .list()
          .where((entity) =>
              entity is File &&
              p.basename(entity.path).startsWith('vyavahaar_autobackup_') &&
              entity.path.endsWith('.zip'))
          .cast<File>()
          .toList();

      if (files.length <= _maxRetainedBackups) return;

      files.sort((a, b) => b.path.compareTo(a.path));
      for (final oldFile in files.skip(_maxRetainedBackups)) {
        await oldFile.delete();
      }
    } catch (_) {}
  }
}
