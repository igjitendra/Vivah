import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/native_platform_service.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/entities/entities.dart';

class NotificationPreferencesState {
  final bool liveCountdownEnabled;
  final DateTime? lastBackupAt;
  final Map<String, String> reminderTimes;

  const NotificationPreferencesState({
    this.liveCountdownEnabled = true,
    this.lastBackupAt,
    this.reminderTimes = const {},
  });

  NotificationPreferencesState copyWith({
    bool? liveCountdownEnabled,
    DateTime? lastBackupAt,
    Map<String, String>? reminderTimes,
  }) {
    return NotificationPreferencesState(
      liveCountdownEnabled: liveCountdownEnabled ?? this.liveCountdownEnabled,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
      reminderTimes: reminderTimes ?? this.reminderTimes,
    );
  }
}

class NotificationPreferencesNotifier
    extends StateNotifier<NotificationPreferencesState> {
  final Ref _ref;
  static const _kLiveNotify = 'live_countdown_notification_enabled';
  static const _kLastBackup = 'last_backup_iso';
  static const _kBackupSnooze = 'backup_banner_snoozed_until';
  static const _kReminderTimes = 'reminder_times_json';

  DateTime? _snoozedUntil;

  NotificationPreferencesNotifier(this._ref)
      : super(const NotificationPreferencesState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = _ref.read(settingsRepositoryProvider);
      final liveRaw = await repo.getSetting(_kLiveNotify);
      final backupIso = await repo.getSetting(_kLastBackup);
      final snoozeIso = await repo.getSetting(_kBackupSnooze);
      final timesRaw = await repo.getSetting(_kReminderTimes);
      Map<String, String> parsedTimes = const {};
      if (timesRaw != null && timesRaw.isNotEmpty) {
        try {
          final decoded = jsonDecode(timesRaw);
          if (decoded is Map) {
            parsedTimes = decoded.map(
              (k, v) => MapEntry(k.toString(), v.toString()),
            );
          }
        } catch (_) {}
      }
      _snoozedUntil = snoozeIso != null ? DateTime.tryParse(snoozeIso) : null;
      state = NotificationPreferencesState(
        liveCountdownEnabled: liveRaw != 'false',
        lastBackupAt: backupIso != null ? DateTime.tryParse(backupIso) : null,
        reminderTimes: parsedTimes,
      );
    } catch (_) {}
  }

  String timeForReminder(String reminderId) =>
      state.reminderTimes[reminderId] ?? '09:00';

  Future<void> setReminderTime(String reminderId, String hhMm) async {
    final next = Map<String, String>.from(state.reminderTimes);
    next[reminderId] = hhMm;
    state = state.copyWith(reminderTimes: next);
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(_kReminderTimes, jsonEncode(next));
    } catch (_) {}
  }

  Future<void> removeReminderTime(String reminderId) async {
    if (!state.reminderTimes.containsKey(reminderId)) return;
    final next = Map<String, String>.from(state.reminderTimes)
      ..remove(reminderId);
    state = state.copyWith(reminderTimes: next);
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(_kReminderTimes, jsonEncode(next));
    } catch (_) {}
  }

  bool isBackupDue({required int totalEntries}) {
    if (totalEntries < 3) return false;
    final now = DateTime.now();
    if (_snoozedUntil != null && _snoozedUntil!.isAfter(now)) return false;
    if (state.lastBackupAt == null) return true;
    return now.difference(state.lastBackupAt!).inDays >= 7;
  }

  Future<void> markBackupCompleted() async {
    final now = DateTime.now();
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(_kLastBackup, now.toIso8601String());
    } catch (_) {}
    state = state.copyWith(lastBackupAt: now);
  }

  Future<void> snoozeBackupBanner() async {
    final until = DateTime.now().add(const Duration(days: 3));
    _snoozedUntil = until;
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(_kBackupSnooze, until.toIso8601String());
    } catch (_) {}
    state = state.copyWith();
  }

  Future<void> setLiveCountdownEnabled(
    bool enabled, {
    required List<Event> activeEvents,
    required List<ReminderRow> reminders,
    required AppLocalizations l10n,
  }) async {
    if (enabled) {
      await NativePlatformService.requestNotificationPermission();
    }
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(_kLiveNotify, enabled.toString());
    } catch (_) {}
    state = state.copyWith(liveCountdownEnabled: enabled);
    await NativePlatformService.syncEventAndReminderAlerts(
      activeEvents: activeEvents,
      reminders: reminders,
      l10n: l10n,
      liveNotificationEnabled: enabled,
      reminderTimes: state.reminderTimes,
    );
  }

  /// Syncs any reminders snoozed (+24h) directly from the Android notification shade.
  Future<void> applyPendingNativeSnoozes(AppDatabase db) async {
    final snoozed = await NativePlatformService.consumePendingSnoozes();
    if (snoozed.isEmpty) return;
    for (final entry in snoozed.entries) {
      final rem = await db.remindersDao.getReminderById(entry.key);
      if (rem != null) {
        await db.remindersDao.updateReminder(
          id: rem.id,
          title: rem.title,
          reminderDate: entry.value,
          notes: rem.notes,
          entryId: rem.entryId,
        );
      }
    }
  }

  Future<void> sendTestBigNotification(AppLocalizations l10n,
      {Event? nextEvent}) async {
    await NativePlatformService.requestNotificationPermission();
    if (nextEvent != null) {
      await NativePlatformService.showLiveEventCountdown(
        event: nextEvent,
        l10n: l10n,
        forceShow: true,
      );
    } else {
      await NativePlatformService.showBigAlert(
        id: 9555,
        title: l10n.appName,
        body: l10n.appTagline,
        badge: l10n.liveCountdownPin,
        steps: [
          l10n.onboardingPillLedger,
          l10n.onboardingPillSlip,
          l10n.onboardingPillOffline,
        ],
        route: '/reminders',
        actionPrimaryLabel: l10n.reminderOpenAction,
      );
    }
  }
}

final notificationPrefsProvider = StateNotifierProvider<
    NotificationPreferencesNotifier, NotificationPreferencesState>((ref) {
  return NotificationPreferencesNotifier(ref);
});

/// Helper to sync all upcoming events, reminders & custom reminder times with Android alarms.
Future<void> syncNotificationState(
  WidgetRef ref,
  BuildContext context, {
  required List<Event> activeEvents,
  required List<ReminderRow> reminders,
}) async {
  final l10n = AppLocalizations.of(context);
  final prefs = ref.read(notificationPrefsProvider);
  await NativePlatformService.syncEventAndReminderAlerts(
    activeEvents: activeEvents,
    reminders: reminders,
    l10n: l10n,
    liveNotificationEnabled: prefs.liveCountdownEnabled,
    reminderTimes: prefs.reminderTimes,
  );
}
