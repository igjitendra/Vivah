import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/app_providers.dart';
import '../../domain/entities/entities.dart';
import '../../domain/enums/transaction_enums.dart';
import '../localization/locale_notifier.dart';
import '../utils/date_utils.dart';
import 'native_platform_service.dart';

/// Watches live summary, events, reminders, and active locale to keep Android
/// Home Screen Widgets continuously synchronized with offline SQLite state.
final widgetSyncProvider = Provider<void>((ref) {
  if (kIsWeb || !Platform.isAndroid) return;

  final summary = ref.watch(dashboardSummaryProvider).value;
  final events = ref.watch(activeEventsListProvider).value ?? const <Event>[];
  final pendingReminders = ref.watch(pendingRemindersCountProvider).value ?? 0;
  final locale = ref.watch(localeProvider);

  if (summary == null) return;

  final todayIso = AppDateUtils.getTodayIsoString();
  final upcoming = events
      .where((e) =>
          e.status != EventStatus.cancelled &&
          e.status != EventStatus.completed &&
          e.eventDate.compareTo(todayIso) >= 0)
      .toList()
    ..sort((a, b) => a.eventDate.compareTo(b.eventDate));

  final next = upcoming.isNotEmpty ? upcoming.first : null;
  int daysLeft = -1;
  if (next != null) {
    final parsed = DateTime.tryParse(next.eventDate);
    if (parsed != null) {
      final now = DateTime.now();
      final todayMidnight = DateTime(now.year, now.month, now.day);
      final targetMidnight = DateTime(parsed.year, parsed.month, parsed.day);
      daysLeft = targetMidnight.difference(todayMidnight).inDays;
      if (daysLeft < 0) daysLeft = 0;
    }
  }

  NativePlatformService.syncHomeWidgets(
    milaPaise: summary.totalReceivedPaise,
    diyaPaise: summary.totalGivenPaise,
    entryCount: summary.totalEntries,
    peopleCount: summary.totalPeople,
    pendingReminders: pendingReminders,
    langCode: locale.languageCode,
    nextEventId: next?.id,
    nextEventTitle: next?.title,
    nextEventDate: next?.eventDate,
    nextEventVenue: next?.venue,
    nextEventDaysLeft: daysLeft,
  );
});
