import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_providers.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/unicode_search_utils.dart';
import '../../../core/services/native_platform_service.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/app_nav_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../../shared/widgets/express_squish.dart';

/// Quick Return Shagun Lookup ("किसने कितना दिया था?").
/// Searches relatives and shows pure separated Received vs Given history
/// with a 1-tap button to schedule a return shagun entry.
class NautaLookupScreen extends ConsumerStatefulWidget {
  const NautaLookupScreen({super.key});

  @override
  ConsumerState<NautaLookupScreen> createState() => _NautaLookupScreenState();
}

class _NautaLookupScreenState extends ConsumerState<NautaLookupScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _voiceSearch(AppLocalizations l10n) async {
    final spoken = await NativePlatformService.startVoiceInput(
      languageCode: l10n.locale.languageCode,
      prompt: l10n.voiceSpeakPrompt,
    );
    if (spoken != null && spoken.trim().isNotEmpty && mounted) {
      setState(() {
        _searchCtrl.text = spoken.trim();
        _query = spoken.trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final peopleAsync = ref.watch(activePeopleListProvider);
    final entriesAsync = ref.watch(entriesListProvider(null));

    final people = peopleAsync.value ?? const <Person>[];
    final entries = (entriesAsync.value ?? const <TransactionEntry>[])
        .where((e) => e.archivedAt == null && e.status == TransactionStatus.recorded)
        .toList();

    // Aggregate pure Received & Given totals + latest entry per person
    final Map<String, ({int mila, int diya, TransactionEntry? lastMila, int count})>
        statsByPerson = {};
    for (final e in entries) {
      final prev = statsByPerson[e.personId] ??
          (mila: 0, diya: 0, lastMila: null, count: 0);
      final isRec = e.direction.isReceived;
      final amt = e.amountPaise ?? 0;
      TransactionEntry? nextLastMila = prev.lastMila;
      if (isRec &&
          (nextLastMila == null ||
              e.transactionDate.compareTo(nextLastMila.transactionDate) >= 0)) {
        nextLastMila = e;
      }
      statsByPerson[e.personId] = (
        mila: prev.mila + (isRec ? amt : 0),
        diya: prev.diya + (!isRec ? amt : 0),
        lastMila: nextLastMila,
        count: prev.count + 1,
      );
    }

    final filtered = people.where((p) {
      if (_query.trim().isEmpty) return true;
      return UnicodeSearchUtils.matches(p.fullName, _query) ||
          UnicodeSearchUtils.matches(p.village ?? '', _query) ||
          UnicodeSearchUtils.matches(p.city ?? '', _query) ||
          UnicodeSearchUtils.matches(p.relationshipLabel ?? '', _query);
    }).toList()
      ..sort((a, b) {
        final sa = statsByPerson[a.id]?.mila ?? 0;
        final sb = statsByPerson[b.id]?.mila ?? 0;
        return sb.compareTo(sa);
      });

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: AppNavUtils.maybeBackLeading(
          context,
          iconColor: semantic.textPrimary,
        ),
        title: Text(
          l10n.nautaLookupTitle,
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
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: semantic.cardBg,
              border: Border(bottom: BorderSide(color: semantic.cardBorder)),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              style: TextStyle(color: semantic.textPrimary, fontSize: 14.5),
              decoration: InputDecoration(
                hintText: l10n.nautaSearchHint,
                hintStyle:
                    TextStyle(color: semantic.textSecondary, fontSize: 13.5),
                prefixIcon: Icon(Icons.search_rounded,
                    color: semantic.textSecondary, size: 20),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_query.isNotEmpty)
                      IconButton(
                        icon: Icon(Icons.clear,
                            size: 18, color: semantic.textSecondary),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      ),
                    IconButton(
                      icon: Icon(Icons.mic_rounded,
                          size: 20, color: semantic.primary),
                      onPressed: () => _voiceSearch(l10n),
                    ),
                  ],
                ),
                filled: true,
                fillColor: semantic.cardSubtleBg,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: semantic.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: semantic.cardBorder),
                ),
              ),
            ),
          ),

          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      l10n.tr('No results', 'कोई परिणाम नहीं', 'کوئی نتیجہ نہیں'),
                      style: TextStyle(
                          color: semantic.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, idx) {
                      final p = filtered[idx];
                      final st = statsByPerson[p.id];
                      final mila = st?.mila ?? 0;
                      final diya = st?.diya ?? 0;
                      final lastMila = st?.lastMila;
                      final place = [
                        if (p.village != null && p.village!.trim().isNotEmpty)
                          p.village!.trim(),
                        if (p.city != null && p.city!.trim().isNotEmpty)
                          p.city!.trim(),
                      ].join(', ');

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: semantic.cardBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: semantic.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => context.push('/people/${p.id}'),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.fullName,
                                          style: TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w800,
                                            color: semantic.textPrimary,
                                          ),
                                        ),
                                        if (place.isNotEmpty ||
                                            (p.relationshipLabel ?? '')
                                                .isNotEmpty)
                                          Text(
                                            [
                                              if ((p.relationshipLabel ?? '')
                                                  .isNotEmpty)
                                                p.relationshipLabel!,
                                              if (place.isNotEmpty) place,
                                            ].join(' • '),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: semantic.textSecondary,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                                ExpressSquish(
                                  onTap: () => context.push(
                                      '/entry/new?direction=given&personId=${p.id}'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: semantic.primary,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      l10n.planReturnBtn,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: semantic.onVibrant,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: semantic.milaContainer,
                                      borderRadius: BorderRadius.circular(10),
                                      border:
                                          Border.all(color: semantic.milaBorder),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.received,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: semantic.mila,
                                          ),
                                        ),
                                        Text(
                                          CurrencyUtils.formatPaise(mila),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: semantic.mila,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: semantic.diyaContainer,
                                      borderRadius: BorderRadius.circular(10),
                                      border:
                                          Border.all(color: semantic.diyaBorder),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.given,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: semantic.diya,
                                          ),
                                        ),
                                        Text(
                                          CurrencyUtils.formatPaise(diya),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w800,
                                            color: semantic.diya,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (lastMila != null) ...[
                              const SizedBox(height: 7),
                              Text(
                                [
                                  '${l10n.suggestedReturnLabel}: ${CurrencyUtils.formatPaise(lastMila.amountPaise ?? 0)}',
                                  if ((lastMila.eventTitle ?? '').isNotEmpty)
                                    lastMila.eventTitle!,
                                  AppDateUtils.formatIsoDate(
                                      lastMila.transactionDate,
                                      l10n.locale.languageCode),
                                ].join(' • '),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: semantic.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
