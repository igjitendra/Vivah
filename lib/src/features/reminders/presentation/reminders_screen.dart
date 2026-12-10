import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_providers.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/native_platform_service.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/app_nav_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/database/app_database.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../../shared/widgets/vyavahaar_loading.dart';
import '../data/live_notification_notifier.dart';

enum _ReminderFilter { all, pending, todayOrOverdue, done }

class _LinkedEntryPreview {
  final String entryId;
  final String personName;
  final int amountPaise;
  final String direction;
  final String transactionDate;

  const _LinkedEntryPreview({
    required this.entryId,
    required this.personName,
    required this.amountPaise,
    required this.direction,
    required this.transactionDate,
  });
}

/// Manages follow-up reminders with Date + Time scheduling, Android notification
/// deep-linking (`/reminders?id=<id>`), linked Bahi transaction jump, and 1-tap snooze.
class RemindersScreen extends ConsumerStatefulWidget {
  final String? initialReminderId;

  const RemindersScreen({super.key, this.initialReminderId});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  _ReminderFilter _filter = _ReminderFilter.all;
  String? _handledInitialId;

  Future<void> _syncAlertsNow({bool requestPerm = false}) async {
    if (requestPerm) {
      await NativePlatformService.requestNotificationPermission();
    }
    if (!mounted) return;
    final db = ref.read(databaseProvider);
    final events = ref.read(activeEventsListProvider).value ?? const [];
    final allRems = await db.remindersDao.watchAllReminders().first;
    if (!mounted) return;
    await syncNotificationState(
      ref,
      context,
      activeEvents: events,
      reminders: allRems,
    );
  }

  Future<_LinkedEntryPreview?> _loadLinkedEntry(
    AppDatabase db,
    String? entryId,
  ) async {
    if (entryId == null || entryId.trim().isEmpty) return null;
    try {
      final rows = await db.customSelect(
        '''
        SELECT e.id, e.amount_paise, e.direction, e.transaction_date,
               p.full_name AS person_name
        FROM entries e
        LEFT JOIN people p ON p.id = e.person_id
        WHERE e.id = ?
        LIMIT 1
        ''',
        variables: [drift.Variable.withString(entryId)],
      ).get();
      if (rows.isEmpty) return null;
      final d = rows.first.data;
      return _LinkedEntryPreview(
        entryId: d['id']?.toString() ?? entryId,
        personName: d['person_name']?.toString() ?? '—',
        amountPaise: (d['amount_paise'] as num?)?.toInt() ?? 0,
        direction: d['direction']?.toString() ?? 'received',
        transactionDate: d['transaction_date']?.toString() ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  String _formatTimeDisplay(String hhMm) {
    final parts = hhMm.split(':');
    final h = (int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 9).clamp(0, 23);
    final m = (int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0).clamp(0, 59);
    final period = h >= 12 ? 'PM' : 'AM';
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '$hour12:${m.toString().padLeft(2, '0')} $period';
  }

  String _todayIso() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _toggleComplete(ReminderRow item, bool completed) async {
    final db = ref.read(databaseProvider);
    await db.remindersDao.markCompleted(item.id, completed);
    if (completed) {
      await NativePlatformService.cancelAlert(
        NativePlatformService.reminderNotificationId(item.id),
      );
    }
    await _syncAlertsNow();
  }

  Future<void> _snoozeOneDay(ReminderRow item, AppLocalizations l10n) async {
    final base = DateTime.tryParse(item.reminderDate) ?? DateTime.now();
    final today = DateTime.now();
    final minBase = DateTime(today.year, today.month, today.day);
    final effectiveBase = base.isBefore(minBase) ? minBase : base;
    final nextDay = effectiveBase.add(const Duration(days: 1));
    final nextIso = '${nextDay.year.toString().padLeft(4, '0')}-'
        '${nextDay.month.toString().padLeft(2, '0')}-'
        '${nextDay.day.toString().padLeft(2, '0')}';

    final db = ref.read(databaseProvider);
    await db.remindersDao.updateReminder(
      id: item.id,
      title: item.title,
      reminderDate: nextIso,
      notes: item.notes,
      entryId: item.entryId,
    );
    if (item.isCompleted) {
      await db.remindersDao.markCompleted(item.id, false);
    }
    await _syncAlertsNow(requestPerm: true);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.reminderSnoozedToast)),
    );
  }

  Future<void> _deleteReminder(ReminderRow item, AppLocalizations l10n) async {
    final db = ref.read(databaseProvider);
    await db.remindersDao.deleteReminder(item.id);
    await NativePlatformService.cancelAlert(
      NativePlatformService.reminderNotificationId(item.id),
    );
    await ref
        .read(notificationPrefsProvider.notifier)
        .removeReminderTime(item.id);
    await _syncAlertsNow();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.reminderDeleted)),
    );
  }

  Future<void> _sendReminderAlertNow(
    ReminderRow item,
    String timeHhMm,
    AppLocalizations l10n,
  ) async {
    await NativePlatformService.requestNotificationPermission();
    await NativePlatformService.showBigAlert(
      id: NativePlatformService.reminderNotificationId(item.id),
      title: item.title,
      body: item.notes?.trim().isNotEmpty == true
          ? item.notes!.trim()
          : '${item.reminderDate} • ${_formatTimeDisplay(timeHhMm)}',
      badge: l10n.remindersTitle,
      steps: [
        '${VyavahaarDateUtils.formatIsoDate(item.reminderDate, l10n.locale.languageCode)} • ${_formatTimeDisplay(timeHhMm)}',
        if (item.notes != null && item.notes!.trim().isNotEmpty)
          item.notes!.trim(),
      ],
      route: '/reminders?id=${Uri.encodeComponent(item.id)}',
      actionPrimaryLabel: l10n.reminderOpenAction,
      snoozeLabel: l10n.reminderSnoozeAction,
      reminderId: item.id,
    );
  }

  Future<void> _showReminderDetailSheet(ReminderRow item) async {
    final db = ref.read(databaseProvider);
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final timeHhMm = ref
        .read(notificationPrefsProvider.notifier)
        .timeForReminder(item.id);
    final linked = await _loadLinkedEntry(db, item.entryId);
    if (!mounted) return;

    final todayIso = _todayIso();
    final isOverdue = !item.isCompleted && item.reminderDate.compareTo(todayIso) < 0;
    final isToday = !item.isCompleted && item.reminderDate == todayIso;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: semantic.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        final statusColor = item.isCompleted
            ? semantic.mila
            : (isOverdue
                ? semantic.diya
                : (isToday ? semantic.primary : semantic.info));
        final statusLabel = item.isCompleted
            ? l10n.reminderDoneAction
            : (isOverdue
                ? l10n.reminderOverdueLabel
                : (isToday ? l10n.today : l10n.reminderUpcomingLabel));

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: semantic.cardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          statusLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: l10n.reminderNotifyTest,
                      onPressed: () =>
                          _sendReminderAlertNow(item, timeHhMm, l10n),
                      icon: Icon(
                        Icons.notifications_active_outlined,
                        color: semantic.primary,
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.reminderEditAction,
                      onPressed: () {
                        Navigator.pop(sheetCtx);
                        _showAddEditReminderSheet(existing: item);
                      },
                      icon: Icon(Icons.edit_outlined, color: semantic.textPrimary),
                    ),
                    IconButton(
                      tooltip: l10n.delete,
                      onPressed: () async {
                        Navigator.pop(sheetCtx);
                        await _deleteReminder(item, l10n);
                      },
                      icon: Icon(Icons.delete_outline_rounded, color: semantic.diya),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: semantic.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_rounded, size: 16, color: semantic.primary),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            VyavahaarDateUtils.formatIsoDate(
                              item.reminderDate,
                              l10n.locale.languageCode,
                            ),
                            style: TextStyle(
                              color: semantic.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.schedule_rounded, size: 16, color: semantic.primary),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            _formatTimeDisplay(timeHhMm),
                            style: TextStyle(
                              color: semantic.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                if (item.notes != null && item.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: semantic.cardSubtleBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: semantic.cardBorder),
                    ),
                    child: Text(
                      item.notes!.trim(),
                      style: TextStyle(
                        color: semantic.textPrimary,
                        fontSize: 13.5,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
                if (linked != null) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      final router = GoRouter.maybeOf(context);
                      router?.push('/entry/${linked.entryId}');
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: semantic.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: semantic.primary.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.receipt_long_rounded,
                            size: 20,
                            color: semantic.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.reminderLinkedEntry,
                                  style: TextStyle(
                                    color: semantic.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11,
                                  ),
                                ),
                                Text(
                                  '${linked.personName} • ${CurrencyUtils.formatPaise(linked.amountPaise)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: semantic.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                            color: semantic.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (item.id.startsWith('rem_budget_') ||
                    item.id.startsWith('rem_borrow_')) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      final router = GoRouter.maybeOf(context);
                      router?.push(
                        NativePlatformService.reminderRouteForId(item.id),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: semantic.warningContainer,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: semantic.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            item.id.startsWith('rem_borrow_')
                                ? Icons.handshake_outlined
                                : Icons.storefront_outlined,
                            size: 20,
                            color: semantic.warning,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              item.id.startsWith('rem_borrow_')
                                  ? l10n.openBudgetBorrowedBtn
                                  : l10n.openBudgetPayeesBtn,
                              style: TextStyle(
                                color: semantic.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                            color: semantic.warning,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          await _toggleComplete(item, !item.isCompleted);
                        },
                        icon: Icon(
                          item.isCompleted
                              ? Icons.replay_rounded
                              : Icons.check_circle_outline_rounded,
                          size: 18,
                        ),
                        label: Text(
                          item.isCompleted
                              ? l10n.reminderReopenAction
                              : l10n.reminderDoneAction,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          await _snoozeOneDay(item, l10n);
                        },
                        icon: const Icon(Icons.update_rounded, size: 18),
                        label: Text(
                          l10n.reminderSnoozeAction,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showAddEditReminderSheet({ReminderRow? existing}) async {
    final db = ref.read(databaseProvider);
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final notifier = ref.read(notificationPrefsProvider.notifier);

    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    DateTime selectedDate = existing != null
        ? (DateTime.tryParse(existing.reminderDate) ??
            DateTime.now().add(const Duration(days: 1)))
        : DateTime.now().add(const Duration(days: 1));

    TimeOfDay selectedTime;
    if (existing != null) {
      final t = notifier.timeForReminder(existing.id).split(':');
      selectedTime = TimeOfDay(
        hour: int.tryParse(t[0]) ?? 9,
        minute: t.length > 1 ? (int.tryParse(t[1]) ?? 0) : 0,
      );
    } else {
      selectedTime = const TimeOfDay(hour: 9, minute: 0);
    }

    String? selectedEntryId = existing?.entryId;
    _LinkedEntryPreview? linkedPreview =
        await _loadLinkedEntry(db, selectedEntryId);
    if (!mounted) {
      titleCtrl.dispose();
      notesCtrl.dispose();
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: semantic.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final dateIso = '${selectedDate.year.toString().padLeft(4, '0')}-'
              '${selectedDate.month.toString().padLeft(2, '0')}-'
              '${selectedDate.day.toString().padLeft(2, '0')}';
          final timeHhMm =
              '${selectedTime.hour.toString().padLeft(2, '0')}:${selectedTime.minute.toString().padLeft(2, '0')}';

          void pickQuickDate(int addDays) {
            final now = DateTime.now();
            final target = DateTime(now.year, now.month, now.day)
                .add(Duration(days: addDays));
            setModalState(() {
              selectedDate = target;
              if (addDays == 0) {
                final soon = now.add(const Duration(minutes: 15));
                selectedTime = TimeOfDay(hour: soon.hour, minute: soon.minute);
              }
            });
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              14,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: semantic.cardBorder,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    existing == null
                        ? l10n.newReminder
                        : l10n.reminderEditAction,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    autofocus: existing == null,
                    decoration: InputDecoration(
                      labelText: l10n.reminderTitleLabel,
                      hintText: l10n.reminderTitleHint,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      ActionChip(
                        label: Text(l10n.today),
                        onPressed: () => pickQuickDate(0),
                      ),
                      ActionChip(
                        label: Text(l10n.reminderSnoozeAction),
                        onPressed: () => pickQuickDate(1),
                      ),
                      ActionChip(
                        label: const Text('+3d'),
                        onPressed: () => pickQuickDate(3),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.calendar_today, size: 15),
                        label: Text(
                          VyavahaarDateUtils.formatIsoDate(
                            dateIso,
                            l10n.locale.languageCode,
                          ),
                        ),
                        onPressed: () async {
                          final now = DateTime.now();
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: selectedDate.isBefore(
                                    DateTime(now.year, now.month, now.day))
                                ? now
                                : selectedDate,
                            firstDate: DateTime(now.year, now.month, now.day),
                            lastDate: DateTime(2050),
                          );
                          if (picked != null) {
                            setModalState(() => selectedDate = picked);
                          }
                        },
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.schedule_rounded, size: 16),
                        label: Text(_formatTimeDisplay(timeHhMm)),
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: ctx,
                            initialTime: selectedTime,
                          );
                          if (picked != null) {
                            setModalState(() => selectedTime = picked);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final chosen = await _pickEntryForReminder(db, l10n, semantic);
                      if (chosen != null) {
                        setModalState(() {
                          selectedEntryId = chosen.entryId;
                          linkedPreview = chosen;
                          if (titleCtrl.text.trim().isEmpty) {
                            titleCtrl.text = chosen.personName;
                          }
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.cardSubtleBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: semantic.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.receipt_long_rounded,
                            size: 18,
                            color: semantic.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              linkedPreview == null
                                  ? l10n.reminderLinkEntryOptional
                                  : '${linkedPreview!.personName} • ${CurrencyUtils.formatPaise(linkedPreview!.amountPaise)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: linkedPreview == null
                                    ? semantic.textSecondary
                                    : semantic.textPrimary,
                                fontWeight: linkedPreview == null
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (linkedPreview != null)
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              onPressed: () => setModalState(() {
                                selectedEntryId = null;
                                linkedPreview = null;
                              }),
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.notesOptional,
                      hintText: l10n.notesOptionalHint,
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text(l10n.cancel),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            final title = titleCtrl.text.trim();
                            if (title.isEmpty) return;

                            final id = existing?.id ??
                                'rem_${DateTime.now().millisecondsSinceEpoch}';
                            if (existing == null) {
                              await db.remindersDao.insertReminder(
                                RemindersCompanion.insert(
                                  id: id,
                                  entryId: drift.Value(selectedEntryId),
                                  reminderDate: dateIso,
                                  title: title,
                                  notes: drift.Value(
                                    notesCtrl.text.trim().isEmpty
                                        ? null
                                        : notesCtrl.text.trim(),
                                  ),
                                ),
                              );
                            } else {
                              await db.remindersDao.updateReminder(
                                id: id,
                                title: title,
                                reminderDate: dateIso,
                                notes: notesCtrl.text,
                                entryId: selectedEntryId,
                              );
                            }
                            await notifier.setReminderTime(id, timeHhMm);
                            await _syncAlertsNow(requestPerm: true);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                            }
                          },
                          child: Text(l10n.save),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    titleCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<_LinkedEntryPreview?> _pickEntryForReminder(
    AppDatabase db,
    AppLocalizations l10n,
    AppSemanticColors semantic,
  ) async {
    final rows = await db.customSelect('''
      SELECT e.id, e.amount_paise, e.direction, e.transaction_date,
             p.full_name AS person_name
      FROM entries e
      LEFT JOIN people p ON p.id = e.person_id
      WHERE e.archived_at IS NULL AND e.status != 'cancelled'
      ORDER BY e.updated_at DESC
      LIMIT 40
    ''').get();
    if (!mounted) return null;

    final entries = rows
        .map((r) => _LinkedEntryPreview(
              entryId: r.data['id']?.toString() ?? '',
              personName: r.data['person_name']?.toString() ?? '—',
              amountPaise: (r.data['amount_paise'] as num?)?.toInt() ?? 0,
              direction: r.data['direction']?.toString() ?? 'received',
              transactionDate: r.data['transaction_date']?.toString() ?? '',
            ))
        .where((e) => e.entryId.isNotEmpty)
        .toList();

    return showModalBottomSheet<_LinkedEntryPreview>(
      context: context,
      backgroundColor: semantic.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.reminderLinkedEntry,
                      style: TextStyle(
                        color: semantic.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                itemCount: entries.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (_, i) {
                  final e = entries[i];
                  return InkWell(
                    onTap: () => Navigator.pop(ctx, e),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.cardSubtleBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: semantic.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  e.personName,
                                  style: TextStyle(
                                    color: semantic.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  e.transactionDate,
                                  style: TextStyle(
                                    color: semantic.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            CurrencyUtils.formatPaise(e.amountPaise),
                            style: TextStyle(
                              color: e.direction == 'given'
                                  ? semantic.diya
                                  : semantic.mila,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<ReminderRow> _applyFilter(List<ReminderRow> all, String todayIso) {
    final sorted = List<ReminderRow>.from(all)
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) {
          return a.isCompleted ? 1 : -1;
        }
        return a.reminderDate.compareTo(b.reminderDate);
      });

    switch (_filter) {
      case _ReminderFilter.all:
        return sorted;
      case _ReminderFilter.pending:
        return sorted.where((r) => !r.isCompleted).toList();
      case _ReminderFilter.todayOrOverdue:
        return sorted
            .where((r) => !r.isCompleted && r.reminderDate.compareTo(todayIso) <= 0)
            .toList();
      case _ReminderFilter.done:
        return sorted.where((r) => r.isCompleted).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(databaseProvider);
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final notifyPrefs = ref.watch(notificationPrefsProvider);
    final todayIso = _todayIso();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: AppNavUtils.maybeBackLeading(
          context,
          iconColor: semantic.textPrimary,
        ),
        title: Text(
          l10n.remindersTitle,
          style: TextStyle(
            color: semantic.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: -0.2,
          ),
        ),
        backgroundColor: semantic.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: semantic.textPrimary),
        actions: [
          IconButton(
            tooltip: l10n.reminderNotifyTest,
            onPressed: () {
              final events = ref.read(activeEventsListProvider).value ?? const [];
              final today = _todayIso();
              final next = events
                  .where((e) => !e.isArchived && e.eventDate.compareTo(today) >= 0)
                  .toList()
                ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
              ref.read(notificationPrefsProvider.notifier).sendTestBigNotification(
                    l10n,
                    nextEvent: next.isNotEmpty ? next.first : null,
                  );
            },
            icon: Icon(Icons.notifications_active_outlined, color: semantic.primary),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ExpressSquish(
          scale: 0.94,
          onTap: () => _showAddEditReminderSheet(),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: semantic.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: semantic.primary.withValues(alpha: 0.36),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(Icons.add, color: semantic.onVibrant, size: 24),
          ),
        ),
      ),
      body: StreamBuilder<List<ReminderRow>>(
        stream: db.remindersDao.watchAllReminders(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const VyavahaarSkeletonList(
              key: ValueKey('reminders_loading'),
            );
          }

          final all = snapshot.data ?? const <ReminderRow>[];

          // Deep-link from Android notification or Dashboard row: open exact Reminder Detail sheet once!
          if (widget.initialReminderId != null &&
              _handledInitialId != widget.initialReminderId &&
              all.isNotEmpty) {
            ReminderRow? match;
            for (final r in all) {
              if (r.id == widget.initialReminderId) {
                match = r;
                break;
              }
            }
            if (match != null) {
              _handledInitialId = widget.initialReminderId;
              final target = match;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _showReminderDetailSheet(target);
                }
              });
            }
          }

          final pendingCount = all.where((r) => !r.isCompleted).length;
          final dueCount = all
              .where((r) => !r.isCompleted && r.reminderDate.compareTo(todayIso) <= 0)
              .length;
          final doneCount = all.where((r) => r.isCompleted).length;
          final visible = _applyFilter(all, todayIso);

          return Column(
            children: [
              // Filter bar
              Container(
                width: double.infinity,
                color: semantic.cardBg,
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChipPill(
                        label: '${l10n.reminderAllFilter} (${all.length})',
                        selected: _filter == _ReminderFilter.all,
                        semantic: semantic,
                        onTap: () => setState(() => _filter = _ReminderFilter.all),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipPill(
                        label: '${l10n.pending} ($pendingCount)',
                        selected: _filter == _ReminderFilter.pending,
                        semantic: semantic,
                        onTap: () =>
                            setState(() => _filter = _ReminderFilter.pending),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipPill(
                        label: '${l10n.today} ($dueCount)',
                        selected: _filter == _ReminderFilter.todayOrOverdue,
                        semantic: semantic,
                        onTap: () => setState(
                          () => _filter = _ReminderFilter.todayOrOverdue,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _FilterChipPill(
                        label: '${l10n.reminderDoneAction} ($doneCount)',
                        selected: _filter == _ReminderFilter.done,
                        semantic: semantic,
                        onTap: () =>
                            setState(() => _filter = _ReminderFilter.done),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: VyavahaarRefreshWrapper(
                  ensureScrollable: visible.isEmpty,
                  onRefresh: () => runVyavahaarRefresh(() async {
                    ref.invalidate(pendingRemindersCountProvider);
                    if (mounted) setState(() {});
                  }),
                  child: VyavahaarReloadSwitcher(
                    child: visible.isEmpty
                        ? Column(
                            key: ValueKey('reminders_empty_${_filter.name}'),
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.notifications_none_rounded,
                                size: 60,
                                color: semantic.textSecondary.withValues(alpha: 0.45),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                l10n.noReminders,
                                style: TextStyle(
                                  fontSize: 16,
                                  color: semantic.textPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.noRemindersSubtitle,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: semantic.textSecondary,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            key: ValueKey('reminders_list_${_filter.name}_${visible.length}'),
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              AppSpacing.sm,
                              AppSpacing.md,
                              90,
                            ),
                            itemCount: visible.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final item = visible[index];
                          final isOverdue = !item.isCompleted &&
                              item.reminderDate.compareTo(todayIso) < 0;
                          final isToday = !item.isCompleted &&
                              item.reminderDate == todayIso;
                          final timeHhMm =
                              notifyPrefs.reminderTimes[item.id] ?? '09:00';
                          final highlighted =
                              widget.initialReminderId == item.id;
                          final accentColor = item.isCompleted
                              ? semantic.mila
                              : (isOverdue
                                  ? semantic.diya
                                  : (isToday
                                      ? semantic.primary
                                      : semantic.info));

                          return Dismissible(
                            key: Key(item.id),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: semantic.diya,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(Icons.delete_outline, color: Colors.white),
                            ),
                            onDismissed: (_) => _deleteReminder(item, l10n),
                            child: InkWell(
                              onTap: () => _showReminderDetailSheet(item),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: highlighted
                                      ? semantic.primary.withValues(alpha: 0.08)
                                      : semantic.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: highlighted
                                        ? semantic.primary
                                        : semantic.cardBorder,
                                    width: highlighted ? 1.5 : 1,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    InkWell(
                                      onTap: () => _toggleComplete(
                                        item,
                                        !item.isCompleted,
                                      ),
                                      borderRadius: BorderRadius.circular(20),
                                      child: Padding(
                                        padding: const EdgeInsets.only(
                                          top: 2,
                                          right: 10,
                                          bottom: 4,
                                        ),
                                        child: Icon(
                                          item.isCompleted
                                              ? Icons.check_circle_rounded
                                              : Icons.radio_button_unchecked_rounded,
                                          color: item.isCompleted
                                              ? semantic.mila
                                              : accentColor,
                                          size: 24,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.title,
                                                  maxLines: 2,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                    decoration: item.isCompleted
                                                        ? TextDecoration.lineThrough
                                                        : null,
                                                    color: item.isCompleted
                                                        ? semantic.textSecondary
                                                        : semantic.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              if (!item.isCompleted &&
                                                  (isOverdue || isToday))
                                                Container(
                                                  margin: const EdgeInsets.only(
                                                    left: 6,
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: accentColor
                                                        .withValues(alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    isOverdue
                                                        ? l10n.reminderOverdueLabel
                                                        : l10n.today,
                                                    style: TextStyle(
                                                      fontSize: 10.5,
                                                      fontWeight: FontWeight.w800,
                                                      color: accentColor,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Wrap(
                                            spacing: 10,
                                            runSpacing: 2,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.event_rounded,
                                                    size: 13,
                                                    color: semantic.textSecondary,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(
                                                      '${VyavahaarDateUtils.formatIsoDate(item.reminderDate, l10n.locale.languageCode)} • ${_formatTimeDisplay(timeHhMm)}',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        color:
                                                            semantic.textSecondary,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              if (item.entryId != null)
                                                Icon(
                                                  Icons.link_rounded,
                                                  size: 14,
                                                  color: semantic.primary,
                                                ),
                                            ],
                                          ),
                                          if (item.notes != null &&
                                              item.notes!.trim().isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              item.notes!.trim(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: semantic.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 20,
                                      color: semantic.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _FilterChipPill({
    required this.label,
    required this.selected,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? semantic.primary.withValues(alpha: 0.14)
              : semantic.cardSubtleBg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? semantic.primary : semantic.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? semantic.primary : semantic.textSecondary,
          ),
        ),
      ),
    );
  }
}
