import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../data/database/app_database.dart';
import '../../domain/entities/entities.dart';
import '../../domain/enums/transaction_enums.dart';
import '../localization/app_localizations.dart';

/// Parsed launch target from an Android notification, launcher shortcut, or widget tap.
class LaunchRouteTarget {
  final String route;
  final bool isQuickIsolated;

  const LaunchRouteTarget({
    required this.route,
    required this.isQuickIsolated,
  });
}

/// Unified native platform bridge for:
/// - Streak-style big Android notifications + live Chronometer countdown
/// - Scheduled offline event/reminder/backup alerts
/// - Native Android speech-to-text voice input
/// - Native Android BiometricPrompt / device credential unlock
/// - Home screen widget live data sync & launcher shortcut deep routing
class NativePlatformService {
  NativePlatformService._();

  static const MethodChannel _channel =
      MethodChannel('com.procsctools.vyavahaar/native');

  static const String _quickPrefix = '__quick__:';
  static bool _routeListenerRegistered = false;
  static bool _notificationPermissionPrompted = false;

  static LaunchRouteTarget? parseRoutePayload(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.startsWith(_quickPrefix)) {
      final clean = raw.substring(_quickPrefix.length);
      if (clean.isEmpty) return null;
      return LaunchRouteTarget(route: clean, isQuickIsolated: true);
    }
    return LaunchRouteTarget(route: raw, isQuickIsolated: false);
  }

  static void registerNotificationRouteListener(
      void Function(String route, bool isQuickIsolated) onRoute) {
    if (kIsWeb || !Platform.isAndroid || _routeListenerRegistered) return;
    _routeListenerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationRoute') {
        final target = parseRoutePayload(call.arguments as String?);
        if (target != null) {
          onRoute(target.route, target.isQuickIsolated);
        }
      }
    });
  }

  static Future<LaunchRouteTarget?> consumeInitialLaunchTarget() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<String>('getInitialRoute');
      return parseRoutePayload(raw);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> consumeInitialRoute() async {
    final target = await consumeInitialLaunchTarget();
    return target?.route;
  }

  static Future<bool> requestNotificationPermission() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>(
              'requestNotificationPermission') ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Computes target DateTime for an Event's date + optional startTime (default 09:00).
  static DateTime eventTargetDateTime(Event event) {
    final base = DateTime.tryParse(event.eventDate) ?? DateTime.now();
    int hour = 9;
    int minute = 0;
    if (event.startTime != null && event.startTime!.contains(':')) {
      final parts = event.startTime!.split(':');
      hour = int.tryParse(parts[0]) ?? 9;
      minute = int.tryParse(parts[1]) ?? 0;
    }
    return DateTime(base.year, base.month, base.day, hour, minute);
  }

  /// Shows/updates the Focus-style big live countdown notification for [event].
  static Future<void> showLiveEventCountdown({
    required Event event,
    required AppLocalizations l10n,
    bool forceShow = false,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final target = eventTargetDateTime(event);
    final now = DateTime.now();
    final diff = target.difference(now);
    final days = diff.isNegative ? 0 : diff.inDays;

    final String daysBadge = days == 0
        ? l10n.tr('Today', 'आज', 'آج')
        : l10n.daysLeftLabel(days);

    final subtitleParts = <String>[
      event.eventDate,
      if (event.venue != null && event.venue!.trim().isNotEmpty)
        event.venue!.trim(),
    ];

    final steps = <String>[
      ...event.functions
          .take(2)
          .map((f) => '${f.title} (${f.functionDate})'),
      ...event.tasks
          .where((t) => t.status != TaskStatus.completed)
          .take(2)
          .map((t) => t.title),
    ].take(2).toList();

    try {
      await _channel.invokeMethod('showLiveCountdown', {
        'title': event.title,
        'subtitle': subtitleParts.join(' • '),
        'daysBadge': daysBadge,
        'targetEpochMillis': target.millisecondsSinceEpoch,
        'steps': steps,
        'bannerImagePath': event.bannerImagePath,
        'openRoute': '/event/${event.id}',
        'counterRoute': '/counter?eventId=${event.id}',
        'actionOpenLabel': l10n.tr('Event', 'कार्यक्रम', 'تقریب'),
        'actionCounterLabel': l10n.tr('Counter', 'काउंटर', 'کاؤنٹر'),
        'actionCloseLabel': l10n.tr('Hide', 'हटाएं', 'بند'),
        'eventKey': '${event.id}_${target.millisecondsSinceEpoch}',
        'forceShow': forceShow,
      });
    } catch (_) {}
  }

  static Future<void> scheduleLiveEventStartAt12Hours({
    required Event event,
    required AppLocalizations l10n,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final target = eventTargetDateTime(event);
    final subtitleParts = <String>[
      event.eventDate,
      if (event.venue != null && event.venue!.trim().isNotEmpty)
        event.venue!.trim(),
    ];
    final steps = <String>[
      ...event.functions
          .take(2)
          .map((f) => '${f.title} (${f.functionDate})'),
      ...event.tasks
          .where((t) => t.status != TaskStatus.completed)
          .take(2)
          .map((t) => t.title),
    ].take(2).toList();

    try {
      await _channel.invokeMethod('scheduleLiveCountdownStart', {
        'title': event.title,
        'subtitle': subtitleParts.join(' • '),
        'daysBadge': l10n.tr('Today', 'आज', 'آج'),
        'targetEpochMillis': target.millisecondsSinceEpoch,
        'steps': steps,
        'bannerImagePath': event.bannerImagePath,
        'openRoute': '/event/${event.id}',
        'counterRoute': '/counter?eventId=${event.id}',
        'actionOpenLabel': l10n.tr('Event', 'कार्यक्रम', 'تقریب'),
        'actionCounterLabel': l10n.tr('Counter', 'काउंटर', 'کاؤنٹر'),
        'actionCloseLabel': l10n.tr('Hide', 'हटाएं', 'بند'),
        'eventKey': '${event.id}_${target.millisecondsSinceEpoch}',
      });
    } catch (_) {}
  }

  static Future<void> cancelLiveEventCountdown() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('cancelLiveCountdown');
      await _channel.invokeMethod('cancelScheduledLiveCountdownStart');
    } catch (_) {}
  }

  static int eventNotificationId(String eventId) =>
      eventId.hashCode.abs() % 50000 + 1000;

  static int reminderNotificationId(String reminderId) =>
      reminderId.hashCode.abs() % 50000 + 52000;

  /// Resolves exact navigation route for a scheduled reminder alert.
  static String reminderRouteForId(String reminderId) {
    if (reminderId.startsWith('rem_budget_')) return '/budget?tab=2';
    if (reminderId.startsWith('rem_borrow_')) return '/budget?tab=3';
    return '/reminders?id=${Uri.encodeComponent(reminderId)}';
  }

  /// Combines `YYYY-MM-DD` and optional `HH:mm` (defaults to 09:00) into DateTime.
  static DateTime? parseReminderTriggerTime(String isoDate, String? hhMm) {
    final dt = DateTime.tryParse(isoDate);
    if (dt == null) return null;
    int hour = 9;
    int minute = 0;
    if (hhMm != null && hhMm.contains(':')) {
      final parts = hhMm.split(':');
      hour = (int.tryParse(parts[0]) ?? 9).clamp(0, 23);
      minute = (int.tryParse(parts[1]) ?? 0).clamp(0, 59);
    }
    return DateTime(dt.year, dt.month, dt.day, hour, minute);
  }

  /// Cancels any scheduled & visible alert notification by ID.
  static Future<void> cancelAlert(int id) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('cancelAlert', {'id': id});
    } catch (_) {}
  }

  /// Consumes reminder IDs snoozed natively (+24h) from the Android notification shade.
  static Future<Map<String, String>> consumePendingSnoozes() async {
    if (kIsWeb || !Platform.isAndroid) return const {};
    try {
      final raw =
          await _channel.invokeMapMethod<String, String>('consumePendingSnoozes');
      return raw ?? const {};
    } catch (_) {
      return const {};
    }
  }

  /// Immediately displays a big Streak-style notification card (alerts / test).
  static Future<void> showBigAlert({
    required int id,
    required String title,
    required String body,
    String? badge,
    List<String> steps = const [],
    String? route,
    String? bannerImagePath,
    String? actionPrimaryLabel,
    String? snoozeLabel,
    String? reminderId,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('showBigAlert', {
        'id': id,
        'title': title,
        'body': body,
        'badge': badge,
        'steps': steps,
        'route': route,
        'bannerImagePath': bannerImagePath,
        'actionPrimaryLabel': actionPrimaryLabel,
        'snoozeLabel': snoozeLabel,
        'reminderId': reminderId,
      });
    } catch (_) {}
  }

  /// Syncs scheduled alerts for upcoming events and pending reminders.
  static Future<void> syncEventAndReminderAlerts({
    required List<Event> activeEvents,
    required List<ReminderRow> reminders,
    required AppLocalizations l10n,
    required bool liveNotificationEnabled,
    Map<String, String> reminderTimes = const {},
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final now = DateTime.now();
    final activeAlertIds = <int>[];

    // 1. Live Focus-style big notification auto-turns ON when <= 12 hours remain
    // before the nearest upcoming event (and schedules background alarm at T-12h).
    final upcoming = activeEvents
        .where((e) =>
            !e.isArchived &&
            e.status != EventStatus.cancelled &&
            eventTargetDateTime(e).isAfter(now))
        .toList()
      ..sort(
          (a, b) => eventTargetDateTime(a).compareTo(eventTargetDateTime(b)));

    if (!liveNotificationEnabled || upcoming.isEmpty) {
      await cancelLiveEventCountdown();
    } else {
      if (!_notificationPermissionPrompted) {
        _notificationPermissionPrompted = true;
        await requestNotificationPermission();
      }
      final nearest = upcoming.first;
      final remaining = eventTargetDateTime(nearest).difference(now);
      if (remaining <= const Duration(hours: 12)) {
        await showLiveEventCountdown(event: nearest, l10n: l10n);
      } else {
        try {
          await _channel.invokeMethod('cancelLiveCountdown');
        } catch (_) {}
        await scheduleLiveEventStartAt12Hours(event: nearest, l10n: l10n);
      }
    }

    // 2. Schedule 1-day-before alerts for next 5 upcoming events
    for (final ev in upcoming.take(5)) {
      final target = eventTargetDateTime(ev);
      final dayBefore = target.subtract(const Duration(days: 1));
      if (dayBefore.isAfter(now)) {
        final alertId = eventNotificationId(ev.id);
        activeAlertIds.add(alertId);
        try {
          await _channel.invokeMethod('scheduleAlert', {
            'id': alertId,
            'title': ev.title,
            'body': '${ev.eventDate}${ev.venue != null ? ' • ${ev.venue}' : ''}',
            'badge': l10n.tr('Tomorrow', 'कल', 'کل'),
            'steps': ev.tasks
                .where((t) => t.status != TaskStatus.completed)
                .take(4)
                .map((t) => t.title)
                .toList(),
            'triggerAtEpochMillis': dayBefore.millisecondsSinceEpoch,
            'route': '/event/${ev.id}',
            'bannerImagePath': ev.bannerImagePath,
            'actionPrimaryLabel': l10n.reminderOpenAction,
          });
        } catch (_) {}
      }
    }

    // 3. Schedule pending reminders using custom HH:mm time (default 09:00 AM)
    for (final rem in reminders.where((r) => !r.isCompleted).take(15)) {
      final hhMm = reminderTimes[rem.id] ?? '09:00';
      final fireAt = parseReminderTriggerTime(rem.reminderDate, hhMm);
      if (fireAt == null) continue;
      if (fireAt.isAfter(now)) {
        final alertId = reminderNotificationId(rem.id);
        activeAlertIds.add(alertId);
        final steps = <String>[
          '${rem.reminderDate} • $hhMm',
          if (rem.notes != null && rem.notes!.trim().isNotEmpty) rem.notes!.trim(),
        ];
        try {
          await _channel.invokeMethod('scheduleAlert', {
            'id': alertId,
            'title': rem.title,
            'body': rem.notes?.trim().isNotEmpty == true
                ? rem.notes!.trim()
                : '${rem.reminderDate} • $hhMm',
            'badge': l10n.remindersTitle,
            'steps': steps,
            'triggerAtEpochMillis': fireAt.millisecondsSinceEpoch,
            'route': reminderRouteForId(rem.id),
            'actionPrimaryLabel': l10n.reminderOpenAction,
            'snoozeLabel': l10n.reminderSnoozeAction,
            'reminderId': rem.id,
          });
        } catch (_) {}
      }
    }

    // 4. Reconcile & cancel any stale alarms from deleted/completed reminders or events
    try {
      await _channel.invokeMethod('reconcileAlerts', {
        'activeIds': activeAlertIds,
      });
    } catch (_) {}
  }

  /// Launches native Android voice recognition dialog and returns spoken text.
  static Future<String?> startVoiceInput({
    required String languageCode,
    required String prompt,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return null;
    final tag = languageCode == 'en'
        ? 'en-IN'
        : (languageCode == 'ur' ? 'ur-IN' : 'hi-IN');
    try {
      return await _channel.invokeMethod<String>('startVoiceInput', {
        'locale': tag,
        'prompt': prompt,
      });
    } catch (_) {
      return null;
    }
  }

  static Future<bool> canUseBiometrics() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('canUseBiometrics') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticateBiometric({
    required String title,
    required String cancelLabel,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('authenticateBiometric', {
            'title': title,
            'cancelLabel': cancelLabel,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Syncs live Bahi totals, reminders count, and upcoming event metadata
  /// to Android Home Screen AppWidgets.
  static Future<void> syncHomeWidgets({
    required int milaPaise,
    required int diyaPaise,
    required int entryCount,
    required int peopleCount,
    required int pendingReminders,
    required String langCode,
    String? nextEventId,
    String? nextEventTitle,
    String? nextEventDate,
    String? nextEventVenue,
    int nextEventDaysLeft = -1,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('syncWidgets', {
        'milaPaise': milaPaise,
        'diyaPaise': diyaPaise,
        'entryCount': entryCount,
        'peopleCount': peopleCount,
        'pendingReminders': pendingReminders,
        'nextEventId': nextEventId,
        'nextEventTitle': nextEventTitle,
        'nextEventDate': nextEventDate,
        'nextEventVenue': nextEventVenue,
        'nextEventDaysLeft': nextEventDaysLeft,
        'langCode': langCode,
      });
    } catch (_) {}
  }

  /// Launches Google Play's native In-App Review sheet when available.
  /// Returns `true` if Play Core launched cleanly, `false` to trigger Store URL fallback.
  static Future<bool> requestPlayInAppReview() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('requestInAppReview') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Checks Google Play Store In-App Update availability and starts the official
  /// Play update flow when an update is published for the installed signature.
  /// Returns `'started'`, `'completed'`, `'available'`, `'none'`, or `'unavailable'`.
  static Future<String> checkPlayInAppUpdate({bool immediate = false}) async {
    if (kIsWeb || !Platform.isAndroid) return 'unavailable';
    try {
      return await _channel.invokeMethod<String>(
            'checkPlayInAppUpdate',
            {'immediate': immediate},
          ) ??
          'unavailable';
    } catch (_) {
      return 'unavailable';
    }
  }
}
