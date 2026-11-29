import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/express_type.dart';
import '../../../core/theme/ui_preferences_notifier.dart';
import '../../../core/utils/responsive.dart';
import '../../../domain/entities/entities.dart';
import '../../../shared/widgets/express_button.dart';
import '../../../shared/widgets/express_settings_kit.dart';
import '../../settings/presentation/settings_subpages.dart';
import '../data/printer_settings_notifier.dart';
import '../services/thermal_receipt_service.dart';
import 'thermal_print_sheet.dart';

/// Opens a compact modal sheet listing paired Bluetooth thermal printers.
Future<PairedThermalDevice?> showPairedPrinterPickerSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = context.l10n;
  final semantic = AppSemanticColors.of(context);
  var devicesFuture = ThermalReceiptService.getPairedPrinters();

  return showModalBottomSheet<PairedThermalDevice>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: semantic.cardBg,
    showDragHandle: true,
    constraints: const BoxConstraints(maxWidth: phoneWidth),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final currentConfig = ref.watch(printerSettingsProvider);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.selectPrinterBtn,
                        style: ExpressType.titleLarge(
                          color: semantic.textPrimary,
                          weight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.refresh_rounded, color: semantic.primary),
                      tooltip: l10n.scanPrintersBtn,
                      onPressed: () {
                        setSheetState(() {
                          devicesFuture =
                              ThermalReceiptService.getPairedPrinters();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FutureBuilder<List<PairedThermalDevice>>(
                  future: devicesFuture,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final devices = snap.data ?? const [];
                    if (devices.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Text(
                          l10n.printerBluetoothOffHint,
                          textAlign: TextAlign.center,
                          style: ExpressType.bodyMedium(
                            color: semantic.textSecondary,
                          ),
                        ),
                      );
                    }
                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 280),
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: devices.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final dev = devices[idx];
                          final isSelected =
                              currentConfig.savedPrinterMac == dev.macAddress;
                          return ListTile(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: isSelected
                                    ? semantic.primary
                                    : semantic.cardBorder,
                              ),
                            ),
                            tileColor: isSelected
                                ? semantic.primary.withValues(alpha: 0.08)
                                : semantic.cardSubtleBg,
                            leading: Icon(
                              Icons.print_rounded,
                              color: isSelected
                                  ? semantic.primary
                                  : semantic.textSecondary,
                            ),
                            title: Text(
                              dev.name.isEmpty ? dev.macAddress : dev.name,
                              style: ExpressType.titleSmall(
                                color: semantic.textPrimary,
                                weight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              dev.macAddress,
                              style: ExpressType.labelSmall(
                                color: semantic.textSecondary,
                              ),
                            ),
                            trailing: isSelected
                                ? Icon(Icons.check_circle_rounded,
                                    color: semantic.primary)
                                : null,
                            onTap: () async {
                              await ref
                                  .read(printerSettingsProvider.notifier)
                                  .setSavedPrinter(
                                    name: dev.name.isEmpty
                                        ? dev.macAddress
                                        : dev.name,
                                    mac: dev.macAddress,
                                  );
                              if (ctx.mounted) Navigator.pop(ctx, dev);
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Settings sub-page for 58mm / 80mm thermal printer pairing, slip toggles, and test print.
class PrinterSettingsPage extends ConsumerWidget {
  const PrinterSettingsPage({super.key});

  Future<void> _editTextPref({
    required BuildContext context,
    required String title,
    required String initialValue,
    required ValueChanged<String> onSave,
  }) async {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final ctrl = TextEditingController(text: initialValue);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: semantic.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(
          title,
          style: ExpressType.titleMedium(color: semantic.textPrimary),
        ),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 48,
          decoration: InputDecoration(labelText: title),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              onSave(ctrl.text);
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: semantic.primary,
              foregroundColor: semantic.onVibrant,
            ),
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final isExpress = uiPrefs.isExpressStyle;
    final config = ref.watch(printerSettingsProvider);
    final notifier = ref.read(printerSettingsProvider.notifier);

    return SettingsSubPageScaffold(
      title: l10n.thermalPrinterTitle,
      isExpressStyle: isExpress,
      isCompact: uiPrefs.compactMode,
      children: [
        SettingsAdaptiveGroup(
          isExpress: isExpress,
          children: [
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.bluetooth_connected_rounded,
              tint: config.hasSavedPrinter ? semantic.mila : semantic.primary,
              title: l10n.savedPrinterLabel,
              value: config.hasSavedPrinter
                  ? config.savedPrinterName!
                  : l10n.noPrinterSelected,
              onTap: () => showPairedPrinterPickerSheet(context, ref),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.straighten_rounded,
              tint: semantic.info,
              title: l10n.paperSizeLabel,
              value: '${config.paperWidthMm}mm',
              onTap: () => showStreakOptionSheet<int>(
                context: context,
                title: l10n.paperSizeLabel,
                options: const [
                  (
                    value: 58,
                    label: '58mm',
                    subtitle: '2 inch pocket printer',
                    icon: Icons.receipt_outlined,
                  ),
                  (
                    value: 80,
                    label: '80mm',
                    subtitle: '3 inch POS roll',
                    icon: Icons.receipt_long_outlined,
                  ),
                ],
                selected: config.paperWidthMm,
                onSelected: notifier.setPaperWidthMm,
              ),
            ),
          ],
        ),
        ExpressSectionLabel(l10n.printReceiptBtn),
        SettingsAdaptiveGroup(
          isExpress: isExpress,
          children: [
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.short_text_rounded,
              tint: semantic.warning,
              title: l10n.receiptHeaderLabel,
              value: config.headerGreeting.isEmpty ? '—' : config.headerGreeting,
              onTap: () => _editTextPref(
                context: context,
                title: l10n.receiptHeaderLabel,
                initialValue: config.headerGreeting,
                onSave: notifier.setHeaderGreeting,
              ),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.notes_rounded,
              tint: semantic.warning,
              title: l10n.receiptFooterLabel,
              value: config.footerNote.isEmpty ? '—' : config.footerNote,
              onTap: () => _editTextPref(
                context: context,
                title: l10n.receiptFooterLabel,
                initialValue: config.footerNote,
                onSave: notifier.setFooterNote,
              ),
            ),
            SettingsAdaptiveToggleRow(
              isExpress: isExpress,
              icon: Icons.qr_code_2_rounded,
              tint: semantic.primary,
              title: l10n.includeQrToggle,
              value: config.includeQrCode,
              onChanged: notifier.setIncludeQrCode,
            ),
            SettingsAdaptiveToggleRow(
              isExpress: isExpress,
              icon: Icons.account_balance_wallet_outlined,
              tint: semantic.mila,
              title: l10n.showBalanceToggle,
              value: config.showRunningBalance,
              onChanged: notifier.setShowRunningBalance,
            ),
            SettingsAdaptiveToggleRow(
              isExpress: isExpress,
              icon: Icons.flash_on_rounded,
              tint: semantic.info,
              title: l10n.autoPrintToggle,
              value: config.autoOpenPrintAfterShagun,
              onChanged: notifier.setAutoOpenPrintAfterShagun,
            ),
          ],
        ),
        const SizedBox(height: 18),
        ExpressButton(
          label: l10n.testPrintBtn,
          icon: Icons.print_outlined,
          expand: true,
          onPressed: () {
            final family =
                ref.read(familyProfileProvider).value ?? const FamilyProfile();
            final receipt = ThermalReceiptService.buildTestReceipt(
              family: family,
              config: config,
              l10n: l10n,
            );
            ThermalPrintSheet.show(context, receipt: receipt);
          },
        ),
      ],
    );
  }
}
