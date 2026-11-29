import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/express_type.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/entities.dart';
import '../../../shared/widgets/express_button.dart';
import '../data/printer_settings_notifier.dart';
import '../domain/thermal_printer_config.dart';
import 'printer_settings_page.dart';
import '../services/thermal_receipt_service.dart';

/// Compact bottom sheet showing a live paper receipt preview with 1-tap actions:
/// Direct Thermal Print, Print PDF, Save PDF, Share Image, and Share PDF.
class ThermalPrintSheet extends ConsumerStatefulWidget {
  final ThermalReceiptData receipt;

  const ThermalPrintSheet({super.key, required this.receipt});

  static Future<void> show(
    BuildContext context, {
    required ThermalReceiptData receipt,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppSemanticColors.of(context).cardBg,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: phoneWidth),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ThermalPrintSheet(receipt: receipt),
    );
  }

  @override
  ConsumerState<ThermalPrintSheet> createState() => _ThermalPrintSheetState();
}

class _ThermalPrintSheetState extends ConsumerState<ThermalPrintSheet> {
  Future<Uint8List>? _previewFuture;
  int? _previewWidthMm;
  bool _busy = false;

  Future<Uint8List> _loadPreview(int widthMm) {
    if (_previewFuture == null || _previewWidthMm != widthMm) {
      _previewWidthMm = widthMm;
      _previewFuture = ThermalReceiptService.renderReceiptPngBytes(
        widget.receipt,
        targetWidthPx: widthMm >= 80 ? 576 : 384,
      );
    }
    return _previewFuture!;
  }

  void _showSnack(String msg, {bool isError = false}) {
    if (!mounted) return;
    final semantic = AppSemanticColors.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? semantic.diya : semantic.mila,
      ),
    );
  }

  Future<void> _runBusy(Future<void> Function() task) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await task();
    } catch (e) {
      if (mounted) _showSnack('${context.l10n.errorGeneric}: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _onThermalPrint(ThermalPrinterConfig config) async {
    final l10n = context.l10n;
    if (!config.hasSavedPrinter) {
      final picked = await showPairedPrinterPickerSheet(context, ref);
      if (picked == null) return;
    }
    final latestConfig = ref.read(printerSettingsProvider);
    await _runBusy(() async {
      final outcome = await ThermalReceiptService.printToThermalBluetooth(
        receipt: widget.receipt,
        config: latestConfig,
        l10n: l10n,
      );
      _showSnack(outcome.message, isError: !outcome.success);
    });
  }

  Future<void> _onPrintPdf(int widthMm) => _runBusy(
        () => ThermalReceiptService.printRollPdf(
          receipt: widget.receipt,
          paperWidthMm: widthMm,
        ),
      );

  Future<void> _onSavePdf(int widthMm) => _runBusy(() async {
        final l10n = context.l10n;
        final saved = await ThermalReceiptService.saveRollPdf(
          receipt: widget.receipt,
          paperWidthMm: widthMm,
          dialogTitle: l10n.savePdfAction,
        );
        if (saved != null) {
          _showSnack(l10n.pdfSavedSuccessMsg);
        }
      });

  Future<void> _onShareImage(int widthMm) => _runBusy(
        () => ThermalReceiptService.shareReceiptImage(
          receipt: widget.receipt,
          paperWidthMm: widthMm,
        ),
      );

  Future<void> _onSharePdf(int widthMm) => _runBusy(
        () => ThermalReceiptService.shareRollPdf(
          receipt: widget.receipt,
          paperWidthMm: widthMm,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final config = ref.watch(printerSettingsProvider);
    final maxH = MediaQuery.sizeOf(context).height * 0.42;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header row with Printer link + 58mm/80mm pill
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.printReceiptBtn,
                        style: ExpressType.titleLarge(
                          color: semantic.textPrimary,
                          weight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      GestureDetector(
                        onTap: () => showPairedPrinterPickerSheet(context, ref),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.print_outlined,
                              size: 14,
                              color: config.hasSavedPrinter
                                  ? semantic.mila
                                  : semantic.primary,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                config.hasSavedPrinter
                                    ? config.savedPrinterName!
                                    : l10n.selectPrinterBtn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ExpressType.labelSmall(
                                  color: config.hasSavedPrinter
                                      ? semantic.mila
                                      : semantic.primary,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // 58mm / 80mm compact toggle
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: const [
                    ButtonSegment(value: 58, label: Text('58mm')),
                    ButtonSegment(value: 80, label: Text('80mm')),
                  ],
                  selected: {config.paperWidthMm},
                  onSelectionChanged: (sel) {
                    ref
                        .read(printerSettingsProvider.notifier)
                        .setPaperWidthMm(sel.first);
                  },
                ),
                const SizedBox(width: 6),
                ExpressIconButton(
                  icon: Icons.tune_rounded,
                  tooltip: l10n.thermalPrinterTitle,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PrinterSettingsPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Live white thermal slip preview
            Container(
              constraints: BoxConstraints(maxHeight: maxH),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: semantic.cardSubtleBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: SingleChildScrollView(
                child: Center(
                  child: Container(
                    width: config.paperWidthMm >= 80 ? 300 : 238,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: FutureBuilder<Uint8List>(
                      future: _loadPreview(config.paperWidthMm),
                      builder: (context, snap) {
                        if (!snap.hasData) {
                          return const SizedBox(
                            height: 180,
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return Image.memory(
                          snap.data!,
                          fit: BoxFit.fitWidth,
                          filterQuality: FilterQuality.medium,
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Primary Direct Bluetooth Thermal Print
            ExpressButton(
              label: l10n.thermalPrintAction,
              icon: Icons.print_rounded,
              expand: true,
              isLoading: _busy,
              onPressed: () => _onThermalPrint(config),
            ),
            const SizedBox(height: 10),

            // Print PDF & Save PDF
            Row(
              children: [
                Expanded(
                  child: ExpressButton(
                    label: l10n.printPdfAction,
                    icon: Icons.picture_as_pdf_outlined,
                    tone: ExpressTone.tonal,
                    compact: true,
                    expand: true,
                    onPressed: _busy ? null : () => _onPrintPdf(config.paperWidthMm),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ExpressButton(
                    label: l10n.savePdfAction,
                    icon: Icons.download_rounded,
                    tone: ExpressTone.tonal,
                    tint: semantic.mila,
                    foregroundColor: semantic.mila,
                    compact: true,
                    expand: true,
                    onPressed: _busy ? null : () => _onSavePdf(config.paperWidthMm),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Share Image & Share PDF
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        _busy ? null : () => _onShareImage(config.paperWidthMm),
                    icon: const Icon(Icons.image_outlined, size: 17),
                    label: Text(
                      l10n.shareImageAction,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        _busy ? null : () => _onSharePdf(config.paperWidthMm),
                    icon: const Icon(Icons.share_outlined, size: 17),
                    label: Text(
                      l10n.sharePdfAction,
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
  }
}

/// Convenience helper for opening the Shagun receipt sheet cleanly from any
/// entry context (fetches linked person/event/items/balance safely).
Future<void> openShagunThermalPrintSheet({
  required BuildContext context,
  required WidgetRef ref,
  required TransactionEntry entry,
}) async {
  final peopleRepo = ref.read(peopleRepositoryProvider);
  final eventsRepo = ref.read(eventsRepositoryProvider);
  final entriesRepo = ref.read(entriesRepositoryProvider);

  // Hydrate full entry if items were not loaded on the passed model.
  final fullEntry = entry.items.isEmpty
      ? (await entriesRepo.getEntryById(entry.id)) ?? entry
      : entry;
  final person = await peopleRepo.getPersonById(fullEntry.personId);
  final event = fullEntry.eventId != null
      ? await eventsRepo.getEventById(fullEntry.eventId!)
      : null;
  final family =
      ref.read(familyProfileProvider).value ?? const FamilyProfile();
  final config = ref.read(printerSettingsProvider);

  int? netBalancePaise;
  if (config.showRunningBalance) {
    final stats = await entriesRepo.getPersonHistoryStats(fullEntry.personId);
    final received = stats['received_paise'] ?? 0;
    final given = stats['given_paise'] ?? 0;
    netBalancePaise = received - given;
  }

  if (!context.mounted) return;
  final receipt = ThermalReceiptService.buildShagunReceipt(
    entry: fullEntry,
    person: person,
    event: event,
    family: family,
    config: config,
    l10n: context.l10n,
    personNetBalancePaise: netBalancePaise,
  );
  await ThermalPrintSheet.show(context, receipt: receipt);
}
