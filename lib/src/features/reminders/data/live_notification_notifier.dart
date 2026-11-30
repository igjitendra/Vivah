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

  const NotificationPreferencesState({
    this.liveCountdownEnabled = true,
    this.lastBackupAt,
  });

  NotificationPreferencesState copyWith({
    bool? liveCountdownEnabled,
    DateTime? lastBackupAt,
  }) {
    return NotificationPreferencesState(
      liveCountdownEnabled: liveCountdownEnabled ?? this.liveCountdownEnabled,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    );
  }
}

class NotificationPreferencesNotifier
    extends StateNotifier<NotificationPreferencesState> {
  final Ref _ref;
  static const _kLiveNotify = 'live_countdown_notification_enabled';
  static const _kLastBackup = 'last_backup_iso';
  static const _kBackupSnooze = 'backup_banner_snoozed_until';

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
      _snoozedUntil = snoozeIso != null ? DateTime.tryParse(snoozeIso) : null;
      state = NotificationPreferencesState(
        liveCountdownEnabled: liveRaw != 'false',
        lastBackupAt: backupIso != null ? DateTime.tryParse(backupIso) : null,
      );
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
    );
  }

  Future<void> sendTestBigNotification(AppLocalizations l10n,
      {Event? nextEvent}) async {
    await NativePlatformService.requestNotificationPermission();
    if (nextEvent != null) {
      await NativePlatformService.showLiveEventCountdown(
        event: nextEvent,
        l10n: l10n,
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
        route: '/events',
      );
    }
  }
}

final notificationPrefsProvider = StateNotifierProvider<
    NotificationPreferencesNotifier, NotificationPreferencesState>((ref) {
  return NotificationPreferencesNotifier(ref);
});

/// Helper to schedule a weekly local backup reminder notification cleanly.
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
  );
}
