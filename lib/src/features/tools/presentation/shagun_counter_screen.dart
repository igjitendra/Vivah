import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_providers.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/native_platform_service.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/app_nav_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../printing/presentation/thermal_print_sheet.dart';

/// Rapid Shagun Desk / Counter Mode for weddings and functions.
/// Supports 1-tap amount chips, Hindi/English voice input, automatic person matching,
/// live session total, and instant thermal slip printing.
class ShagunCounterScreen extends ConsumerStatefulWidget {
  final String? initialEventId;

  const ShagunCounterScreen({super.key, this.initialEventId});

  @override
  ConsumerState<ShagunCounterScreen> createState() =>
      _ShagunCounterScreenState();
}

class _ShagunCounterScreenState extends ConsumerState<ShagunCounterScreen> {
  final _nameCtrl = TextEditingController();
  final _villageCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _nameFocus = FocusNode();

  String? _selectedEventId;
  TransactionDirection _direction = TransactionDirection.received;
  bool _autoPrint = true;
  bool _isSaving = false;
  int _sessionTotalPaise = 0;
  int _sessionCount = 0;

  static const List<int> _quickAmounts = [
    51,
    101,
    201,
    251,
    501,
    1100,
    2100,
    5100,
  ];

  @override
  void initState() {
    super.initState();
    _selectedEventId = widget.initialEventId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _villageCtrl.dispose();
    _amountCtrl.dispose();
    _phoneCtrl.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  Future<void> _speakName(AppLocalizations l10n) async {
    final spoken = await NativePlatformService.startVoiceInput(
      languageCode: l10n.locale.languageCode,
      prompt: l10n.voiceSpeakPrompt,
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() => _nameCtrl.text = spoken.trim());
    }
  }

  Future<void> _saveAndNext() async {
    final l10n = context.l10n;
    final name = _nameCtrl.text.trim();
    final rawAmt = int.tryParse(_amountCtrl.text.trim()) ?? 0;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.personFullNameHint)),
      );
      return;
    }
    if (rawAmt <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.cashAmount)),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final peopleRepo = ref.read(peopleRepositoryProvider);
      final entriesRepo = ref.read(entriesRepositoryProvider);
      final now = DateTime.now();
      final village = _villageCtrl.text.trim();
      final phone = _phoneCtrl.text.trim();

      // Match existing relative by name + village (or create cleanly)
      final existingPeople = await peopleRepo.getAllActivePeople();
      Person? person;
      for (final p in existingPeople) {
        final sameName =
            p.fullName.trim().toLowerCase() == name.toLowerCase();
        final sameVillage = village.isEmpty ||
            (p.village ?? '').trim().toLowerCase() == village.toLowerCase();
        if (sameName && sameVillage) {
          person = p;
          break;
        }
      }

      if (person == null) {
        person = Person(
          id: const Uuid().v4(),
          fullName: name,
          village: village.isEmpty ? null : village,
          phoneNumber: phone.isEmpty ? null : phone,
          createdAt: now,
          updatedAt: now,
        );
        await peopleRepo.createPerson(person);
      }

      final amountPaise = CurrencyUtils.rupeesToPaise(rawAmt);
      final entry = TransactionEntry(
        id: const Uuid().v4(),
        personId: person.id,
        eventId: _selectedEventId,
        direction: _direction,
        transactionType: TransactionType.cash,
        status: TransactionStatus.recorded,
        amountPaise: amountPaise,
        transactionDate: AppDateUtils.getTodayIsoString(),
        createdAt: now,
        updatedAt: now,
        recordedAt: now,
        personName: person.fullName,
        personAddress: person.village ?? person.city,
      );

      await entriesRepo.saveEntryWithItemsAtomic(
        entry: entry,
        items: const [],
      );

      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(entriesListProvider);
      ref.invalidate(activePeopleListProvider);

      if (!mounted) return;
      setState(() {
        _sessionTotalPaise += amountPaise;
        _sessionCount += 1;
        _nameCtrl.clear();
        _villageCtrl.clear();
        _amountCtrl.clear();
        _phoneCtrl.clear();
      });

      if (_autoPrint) {
        await openShagunThermalPrintSheet(
          context: context,
          ref: ref,
          entry: entry,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                '${person.fullName} • ${CurrencyUtils.formatPaise(amountPaise)}'),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: l10n.printReceiptBtn,
              onPressed: () {
                if (mounted) {
                  openShagunThermalPrintSheet(
                    context: context,
                    ref: ref,
                    entry: entry,
                  );
                }
              },
            ),
          ),
        );
      }

      if (mounted) _nameFocus.requestFocus();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final events = ref.watch(activeEventsListProvider).value ?? const <Event>[];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: AppNavUtils.maybeBackLeading(
          context,
          iconColor: semantic.textPrimary,
        ),
        title: Text(
          l10n.shagunCounterTitle,
          style: TextStyle(
            color: semantic.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
        backgroundColor: semantic.cardBg,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Live Session Strip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [semantic.heroStart, semantic.heroEnd],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.sessionTotalLabel,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: semantic.onHeroMuted,
                      ),
                    ),
                    Text(
                      CurrencyUtils.formatPaise(_sessionTotalPaise),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: semantic.onHero,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: semantic.onHero.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '$_sessionCount',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: semantic.heroHighlight,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Direction + Event Selector
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Center(
                    child: Text(
                      l10n.received,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _direction == TransactionDirection.received
                            ? semantic.onVibrant
                            : semantic.mila,
                      ),
                    ),
                  ),
                  selected: _direction == TransactionDirection.received,
                  selectedColor: semantic.mila,
                  backgroundColor: semantic.milaContainer,
                  onSelected: (_) => setState(
                      () => _direction = TransactionDirection.received),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Center(
                    child: Text(
                      l10n.given,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _direction == TransactionDirection.given
                            ? semantic.onVibrant
                            : semantic.diya,
                      ),
                    ),
                  ),
                  selected: _direction == TransactionDirection.given,
                  selectedColor: semantic.diya,
                  backgroundColor: semantic.diyaContainer,
                  onSelected: (_) =>
                      setState(() => _direction = TransactionDirection.given),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (events.isNotEmpty) ...[
            DropdownButtonFormField<String?>(
              value: events.any((e) => e.id == _selectedEventId)
                  ? _selectedEventId
                  : null,
              dropdownColor: semantic.cardBg,
              decoration: InputDecoration(
                labelText: l10n.tabEvents,
                filled: true,
                fillColor: semantic.cardBg,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: semantic.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: semantic.cardBorder),
                ),
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(l10n.allEventsLabel),
                ),
                ...events.map(
                  (e) => DropdownMenuItem<String?>(
                    value: e.id,
                    child: Text(e.title, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _selectedEventId = v),
            ),
            const SizedBox(height: 12),
          ],

          // Input Form Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: semantic.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _nameCtrl,
                  focusNode: _nameFocus,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(fontSize: 16, color: semantic.textPrimary),
                  decoration: InputDecoration(
                    labelText: l10n.personFullName,
                    hintText: l10n.personFullNameHint,
                    suffixIcon: IconButton(
                      icon: Icon(Icons.mic_rounded, color: semantic.primary),
                      onPressed: () => _speakName(l10n),
                    ),
                    filled: true,
                    fillColor: semantic.cardSubtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _villageCtrl,
                        textCapitalization: TextCapitalization.words,
                        style: TextStyle(
                            fontSize: 14.5, color: semantic.textPrimary),
                        decoration: InputDecoration(
                          labelText: l10n.villageOrCity,
                          filled: true,
                          fillColor: semantic.cardSubtleBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        style: TextStyle(
                            fontSize: 14.5, color: semantic.textPrimary),
                        decoration: InputDecoration(
                          labelText: l10n.primaryPhone,
                          filled: true,
                          fillColor: semantic.cardSubtleBg,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Cash Amount + 1-Tap Quick Chips
                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: semantic.textPrimary,
                  ),
                  decoration: InputDecoration(
                    prefixText: '₹ ',
                    labelText: l10n.cashAmount,
                    filled: true,
                    fillColor: semantic.cardSubtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _quickAmounts.map((amt) {
                    return ActionChip(
                      label: Text(
                        '₹$amt',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: semantic.primary,
                        ),
                      ),
                      backgroundColor: semantic.primary.withValues(alpha: 0.1),
                      side: BorderSide(
                          color: semantic.primary.withValues(alpha: 0.3)),
                      onPressed: () {
                        setState(() => _amountCtrl.text = amt.toString());
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.autoPrintToggle,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: semantic.textPrimary,
                        ),
                      ),
                    ),
                    Switch(
                      value: _autoPrint,
                      activeColor: semantic.primary,
                      onChanged: (v) => setState(() => _autoPrint = v),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveAndNext,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: semantic.primary,
                    foregroundColor: semantic.onVibrant,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  icon: _isSaving
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: semantic.onVibrant,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    l10n.saveAndNextBtn,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
