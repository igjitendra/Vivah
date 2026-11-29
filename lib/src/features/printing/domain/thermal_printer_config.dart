import 'dart:convert';

/// Persisted settings for 58mm / 80mm thermal slip printing and PDF roll export.
class ThermalPrinterConfig {
  final int paperWidthMm; // 58 or 80
  final String? savedPrinterName;
  final String? savedPrinterMac;
  final String headerGreeting;
  final String footerNote;
  final bool includeQrCode;
  final bool showRunningBalance;
  final bool autoOpenPrintAfterShagun;

  const ThermalPrinterConfig({
    this.paperWidthMm = 58,
    this.savedPrinterName,
    this.savedPrinterMac,
    this.headerGreeting = '',
    this.footerNote = '',
    this.includeQrCode = true,
    this.showRunningBalance = false,
    this.autoOpenPrintAfterShagun = false,
  });

  int get pixelWidth => paperWidthMm >= 80 ? 576 : 384;

  bool get hasSavedPrinter =>
      savedPrinterMac != null && savedPrinterMac!.trim().isNotEmpty;

  ThermalPrinterConfig copyWith({
    int? paperWidthMm,
    String? savedPrinterName,
    String? savedPrinterMac,
    bool clearSavedPrinter = false,
    String? headerGreeting,
    String? footerNote,
    bool? includeQrCode,
    bool? showRunningBalance,
    bool? autoOpenPrintAfterShagun,
  }) {
    return ThermalPrinterConfig(
      paperWidthMm: paperWidthMm ?? this.paperWidthMm,
      savedPrinterName:
          clearSavedPrinter ? null : (savedPrinterName ?? this.savedPrinterName),
      savedPrinterMac:
          clearSavedPrinter ? null : (savedPrinterMac ?? this.savedPrinterMac),
      headerGreeting: headerGreeting ?? this.headerGreeting,
      footerNote: footerNote ?? this.footerNote,
      includeQrCode: includeQrCode ?? this.includeQrCode,
      showRunningBalance: showRunningBalance ?? this.showRunningBalance,
      autoOpenPrintAfterShagun:
          autoOpenPrintAfterShagun ?? this.autoOpenPrintAfterShagun,
    );
  }

  Map<String, dynamic> toJson() => {
        'paperWidthMm': paperWidthMm,
        'savedPrinterName': savedPrinterName,
        'savedPrinterMac': savedPrinterMac,
        'headerGreeting': headerGreeting,
        'footerNote': footerNote,
        'includeQrCode': includeQrCode,
        'showRunningBalance': showRunningBalance,
        'autoOpenPrintAfterShagun': autoOpenPrintAfterShagun,
      };

  String toJsonString() => jsonEncode(toJson());

  factory ThermalPrinterConfig.fromJsonString(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const ThermalPrinterConfig();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final width = (map['paperWidthMm'] as num?)?.toInt() ?? 58;
      return ThermalPrinterConfig(
        paperWidthMm: width >= 80 ? 80 : 58,
        savedPrinterName: map['savedPrinterName'] as String?,
        savedPrinterMac: map['savedPrinterMac'] as String?,
        headerGreeting: (map['headerGreeting'] as String?) ?? '',
        footerNote: (map['footerNote'] as String?) ?? '',
        includeQrCode: (map['includeQrCode'] as bool?) ?? true,
        showRunningBalance: (map['showRunningBalance'] as bool?) ?? false,
        autoOpenPrintAfterShagun:
            (map['autoOpenPrintAfterShagun'] as bool?) ?? false,
      );
    } catch (_) {
      return const ThermalPrinterConfig();
    }
  }
}

/// Compact key-value line item rendered on a thermal receipt.
class ReceiptLineItem {
  final String label;
  final String value;
  final bool emphasize;

  const ReceiptLineItem({
    required this.label,
    required this.value,
    this.emphasize = false,
  });
}

/// Minimal, zero-fluff receipt payload rendered uniformly to ESC/POS bitmap,
/// 58mm/80mm roll PDF, and shareable PNG image.
class ThermalReceiptData {
  final String docId;
  final String? greeting;
  final String familyHeader;
  final String? familySubline;
  final String title;
  final String? subtitle;
  final String? partyName;
  final String? partySubline;
  final String primaryLabel;
  final String primaryValue;
  final List<ReceiptLineItem> rows;
  final String? qrPayload;
  final String? footerNote;

  const ThermalReceiptData({
    required this.docId,
    this.greeting,
    required this.familyHeader,
    this.familySubline,
    required this.title,
    this.subtitle,
    this.partyName,
    this.partySubline,
    required this.primaryLabel,
    required this.primaryValue,
    this.rows = const [],
    this.qrPayload,
    this.footerNote,
  });
}
