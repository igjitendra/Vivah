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

  /// Shows/updates the Streak-style big live countdown notification for [event].
  static Future<void> showLiveEventCountdown({
    required Event event,
    required AppLocalizations l10n,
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
    ].take(4).toList();

    try {
      await _channel.invokeMethod('showLiveCountdown', {
        'title': event.title,
        'subtitle': subtitleParts.join(' • '),
        'daysBadge': daysBadge,
        'targetEpochMillis': target.millisecondsSinceEpoch,
        'steps': steps,
        'bannerImagePath': event.bannerImagePath,
        'openRoute': '/events/${event.id}',
        'counterRoute': '/counter?eventId=${event.id}',
        'actionOpenLabel': l10n.tr('Event', 'कार्यक्रम', 'تقریب'),
        'actionCounterLabel': l10n.tr('Counter', 'काउंटर', 'کاؤنٹر'),
        'actionCloseLabel': l10n.tr('Hide', 'हटाएं', 'بند'),
      });
    } catch (_) {}
  }

  static Future<void> cancelLiveEventCountdown() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('cancelLiveCountdown');
    } catch (_) {}
  }

  /// Immediately displays a big Streak-style notification card (alerts / test).
  static Future<void> showBigAlert({
    required int id,
    required String title,
    required String body,
    String? badge,
    List<String> steps = const [],
    String? route,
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
      });
    } catch (_) {}
  }

  /// Syncs scheduled alerts for upcoming events and pending reminders.
  static Future<void> syncEventAndReminderAlerts({
    required List<Event> activeEvents,
    required List<ReminderRow> reminders,
    required AppLocalizations l10n,
    required bool liveNotificationEnabled,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final now = DateTime.now();
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    // 1. Live Streak-style notification for nearest upcoming active event
    final upcoming = activeEvents
        .where((e) =>
            !e.isArchived &&
            e.status != EventStatus.cancelled &&
            e.eventDate.compareTo(todayIso) >= 0)
        .toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

    if (liveNotificationEnabled && upcoming.isNotEmpty) {
      await showLiveEventCountdown(event: upcoming.first, l10n: l10n);
    } else if (!liveNotificationEnabled) {
      await cancelLiveEventCountdown();
    }

    // 2. Schedule 1-day-before (9 AM) alerts for next 5 upcoming events
    for (final ev in upcoming.take(5)) {
      final target = eventTargetDateTime(ev);
      final dayBefore = target.subtract(const Duration(days: 1));
      if (dayBefore.isAfter(now)) {
        try {
          await _channel.invokeMethod('scheduleAlert', {
            'id': ev.id.hashCode.abs() % 50000 + 1000,
            'title': ev.title,
            'body': '${ev.eventDate}${ev.venue != null ? ' • ${ev.venue}' : ''}',
            'badge': l10n.tr('Tomorrow', 'कल', 'کل'),
            'steps': ev.tasks
                .where((t) => t.status != TaskStatus.completed)
                .take(4)
                .map((t) => t.title)
                .toList(),
            'triggerAtEpochMillis': dayBefore.millisecondsSinceEpoch,
            'route': '/events/${ev.id}',
          });
        } catch (_) {}
      }
    }

    // 3. Schedule pending reminders (morning 9 AM)
    for (final rem in reminders.where((r) => !r.isCompleted).take(10)) {
      final dt = DateTime.tryParse(rem.reminderDate);
      if (dt == null) continue;
      final fireAt = DateTime(dt.year, dt.month, dt.day, 9, 0);
      if (fireAt.isAfter(now)) {
        try {
          await _channel.invokeMethod('scheduleAlert', {
            'id': rem.id.hashCode.abs() % 50000 + 52000,
            'title': rem.title,
            'body': rem.notes ?? rem.reminderDate,
            'badge': l10n.remindersTitle,
            'steps': <String>[],
            'triggerAtEpochMillis': fireAt.millisecondsSinceEpoch,
            'route': '/reminders',
          });
        } catch (_) {}
      }
    }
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
}
