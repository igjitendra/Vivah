import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/app_providers.dart';
import '../domain/thermal_printer_config.dart';

/// Persists thermal printer & receipt formatting preferences in SQLite settings.
class PrinterSettingsNotifier extends StateNotifier<ThermalPrinterConfig> {
  static const String _storageKey = 'thermal_printer_config_v1';

  final Ref _ref;

  PrinterSettingsNotifier(this._ref) : super(const ThermalPrinterConfig()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await _ref.read(settingsRepositoryProvider).getSetting(_storageKey);
      if (raw != null && mounted) {
        state = ThermalPrinterConfig.fromJsonString(raw);
      }
    } catch (_) {
      // Keep safe defaults when settings store is unavailable (e.g. unit tests).
    }
  }

  Future<void> _save(ThermalPrinterConfig next) async {
    state = next;
    try {
      await _ref
          .read(settingsRepositoryProvider)
          .setSetting(_storageKey, next.toJsonString());
    } catch (_) {}
  }

  Future<void> setPaperWidthMm(int widthMm) =>
      _save(state.copyWith(paperWidthMm: widthMm >= 80 ? 80 : 58));

  Future<void> setSavedPrinter({required String name, required String mac}) =>
      _save(state.copyWith(savedPrinterName: name, savedPrinterMac: mac));

  Future<void> clearSavedPrinter() =>
      _save(state.copyWith(clearSavedPrinter: true));

  Future<void> setHeaderGreeting(String text) =>
      _save(state.copyWith(headerGreeting: text.trim()));

  Future<void> setFooterNote(String text) =>
      _save(state.copyWith(footerNote: text.trim()));

  Future<void> setIncludeQrCode(bool value) =>
      _save(state.copyWith(includeQrCode: value));

  Future<void> setShowRunningBalance(bool value) =>
      _save(state.copyWith(showRunningBalance: value));

  Future<void> setAutoOpenPrintAfterShagun(bool value) =>
      _save(state.copyWith(autoOpenPrintAfterShagun: value));
}

final printerSettingsProvider =
    StateNotifierProvider<PrinterSettingsNotifier, ThermalPrinterConfig>(
  PrinterSettingsNotifier.new,
);
