import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/desktop_share_helper.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../budget/domain/budget_models.dart';
import '../domain/thermal_printer_config.dart';

/// Result of a direct Bluetooth thermal print attempt.
class ThermalPrintOutcome {
  final bool success;
  final String message;

  const ThermalPrintOutcome({required this.success, required this.message});
}

/// Paired Bluetooth thermal printer metadata safe across all platforms.
class PairedThermalDevice {
  final String name;
  final String macAddress;

  const PairedThermalDevice({required this.name, required this.macAddress});
}

/// Generates crisp, minimal thermal receipts (Hindi / Urdu / English + ₹ + QR)
/// and delivers them to Bluetooth ESC/POS printers, 58mm/80mm Roll PDFs,
/// device storage (`Save PDF`), and native sharing (`Image` / `PDF`).
class ThermalReceiptService {
  ThermalReceiptService._();

  static const List<String> _receiptFontFallback = [
    'NotoSansDevanagari',
    'Poppins',
    'sans-serif',
  ];

  // ---------------------------------------------------------------------------
  // 1. Smart, Minimal Receipt Builders (No extra/fluff text)
  // ---------------------------------------------------------------------------

  static ThermalReceiptData buildShagunReceipt({
    required TransactionEntry entry,
    required Person? person,
    required Event? event,
    required FamilyProfile family,
    required ThermalPrinterConfig config,
    required AppLocalizations l10n,
    int? personNetBalancePaise,
  }) {
    final lang = l10n.locale.languageCode;
    final isReceived = entry.direction == TransactionDirection.received;
    final shortId = _shortId(entry.id, 'SHG');
    final dateStr = AppDateUtils.formatLocalizedDate(entry.transactionDate, lang);
    final items = entry.items;

    final giftSummary = items.isEmpty
        ? null
        : items.map((g) {
            final qtyPart = g.quantity > 1
                ? '${g.itemName} ×${g.quantity % 1 == 0 ? g.quantity.toInt() : g.quantity}'
                : g.itemName;
            final metalPart = g.metalType == 'gold'
                ? l10n.tr('Gold', 'सोना', 'سونا')
                : (g.metalType == 'silver' ? l10n.tr('Silver', 'चाँदी', 'چاندی') : null);
            final weightPart = (g.weightGrams != null && g.weightGrams! > 0)
                ? '${g.weightGrams! % 1 == 0 ? g.weightGrams!.toInt() : g.weightGrams}g'
                : null;
            final extra = [if (metalPart != null) metalPart, if (weightPart != null) weightPart].join(' ');
            return extra.isNotEmpty ? '$qtyPart ($extra)' : qtyPart;
          }).join(', ');

    final eventName = event?.title.trim() ?? entry.eventTitle?.trim();
    final partyDisplay = person?.fullName ?? entry.personName ?? '—';
    final partyPlace = _nonEmptyOrNull(person?.village) ??
        _nonEmptyOrNull(person?.city) ??
        _nonEmptyOrNull(entry.personAddress);

    final rows = <ReceiptLineItem>[
      if (eventName != null && eventName.isNotEmpty)
        ReceiptLineItem(label: l10n.receiptEventShort, value: eventName),
      ReceiptLineItem(
        label: l10n.receiptModeShort,
        value: _localizedTxType(entry.transactionType, l10n),
      ),
      if (giftSummary != null && giftSummary.isNotEmpty)
        ReceiptLineItem(label: l10n.receiptGiftShort, value: giftSummary),
      if (config.showRunningBalance && personNetBalancePaise != null)
        ReceiptLineItem(
          label: l10n.receiptRunningTotalShort,
          value: CurrencyUtils.formatPaise(personNetBalancePaise.abs()),
          emphasize: true,
        ),
    ];

    final amt = entry.amountPaise ?? 0;
    final amountText =
        amt > 0 ? CurrencyUtils.formatPaise(amt) : (giftSummary ?? '—');

    return ThermalReceiptData(
      docId: shortId,
      greeting: _nonEmptyOrNull(config.headerGreeting),
      familyHeader: _familyTitle(family),
      familySubline: _familySubline(family),
      title: isReceived ? l10n.received : l10n.given,
      subtitle: '${l10n.receiptNoShort}: #$shortId • $dateStr',
      partyName: partyDisplay,
      partySubline: partyPlace,
      primaryLabel: isReceived ? l10n.received : l10n.given,
      primaryValue: amountText,
      rows: rows,
      qrPayload: config.includeQrCode ? 'VYV|SHG|$shortId|$amt' : null,
      footerNote: _nonEmptyOrNull(config.footerNote),
    );
  }

  static ThermalReceiptData buildExpenseReceipt({
    required BudgetExpense expense,
    String? eventTitle,
    required FamilyProfile family,
    required ThermalPrinterConfig config,
    required AppLocalizations l10n,
  }) {
    final lang = l10n.locale.languageCode;
    final shortId = _shortId(expense.id, 'EXP');
    final dateStr = AppDateUtils.formatLocalizedDate(expense.expenseDate, lang);
    final modeText = [
      expense.paymentMode.toUpperCase(),
      if (expense.upiApp != null && expense.upiApp!.isNotEmpty) expense.upiApp!,
    ].join(' • ');

    final rows = <ReceiptLineItem>[
      if (eventTitle != null && eventTitle.trim().isNotEmpty)
        ReceiptLineItem(label: l10n.receiptEventShort, value: eventTitle.trim()),
      ReceiptLineItem(label: l10n.receiptWorkShort, value: expense.title),
      if (expense.agreedAmountPaise > 0)
        ReceiptLineItem(
          label: l10n.budgetShortDealLabel,
          value: CurrencyUtils.formatPaise(expense.agreedAmountPaise),
        ),
      if (expense.remainingPaise > 0)
        ReceiptLineItem(
          label: l10n.balanceRemainingLabel,
          value: CurrencyUtils.formatPaise(expense.remainingPaise),
          emphasize: true,
        ),
      ReceiptLineItem(label: l10n.receiptModeShort, value: modeText),
      if (expense.upiRef != null && expense.upiRef!.trim().isNotEmpty)
        ReceiptLineItem(label: 'Ref', value: expense.upiRef!.trim()),
    ];

    return ThermalReceiptData(
      docId: shortId,
      greeting: _nonEmptyOrNull(config.headerGreeting),
      familyHeader: _familyTitle(family),
      familySubline: _familySubline(family),
      title: l10n.budgetTabPayees,
      subtitle: '${l10n.receiptNoShort}: #$shortId • $dateStr',
      partyName: expense.vendorName,
      partySubline: _nonEmptyOrNull(expense.vendorPhone),
      primaryLabel: l10n.totalPaidOutLabel,
      primaryValue: CurrencyUtils.formatPaise(expense.paidAmountPaise),
      rows: rows,
      qrPayload: config.includeQrCode
          ? 'VYV|EXP|$shortId|${expense.paidAmountPaise}'
          : null,
      footerNote: _nonEmptyOrNull(config.footerNote),
    );
  }

  static ThermalReceiptData buildBorrowReceipt({
    required FundArrangement arrangement,
    String? eventTitle,
    required FamilyProfile family,
    required ThermalPrinterConfig config,
    required AppLocalizations l10n,
  }) {
    final lang = l10n.locale.languageCode;
    final shortId = _shortId(arrangement.id, 'BRW');
    final dateStr =
        AppDateUtils.formatLocalizedDate(arrangement.takenDate, lang);

    final rows = <ReceiptLineItem>[
      if (eventTitle != null && eventTitle.trim().isNotEmpty)
        ReceiptLineItem(label: l10n.receiptEventShort, value: eventTitle.trim()),
      ReceiptLineItem(
        label: l10n.budgetShortTakenLabel,
        value: CurrencyUtils.formatPaise(arrangement.totalReturnablePaise),
      ),
      if (arrangement.returnedPaise > 0)
        ReceiptLineItem(
          label: l10n.returnedAmountLabel,
          value: CurrencyUtils.formatPaise(arrangement.returnedPaise),
        ),
      if (arrangement.returnTargetDate != null &&
          arrangement.returnTargetDate!.isNotEmpty)
        ReceiptLineItem(
          label: l10n.returnTargetDateLabel,
          value: AppDateUtils.formatLocalizedDate(
            arrangement.returnTargetDate!,
            lang,
          ),
        ),
    ];

    return ThermalReceiptData(
      docId: shortId,
      greeting: _nonEmptyOrNull(config.headerGreeting),
      familyHeader: _familyTitle(family),
      familySubline: _familySubline(family),
      title: l10n.budgetTabBorrowed,
      subtitle: '${l10n.receiptNoShort}: #$shortId • $dateStr',
      partyName: arrangement.lenderName,
      partySubline: _nonEmptyOrNull(arrangement.lenderPhone),
      primaryLabel: arrangement.effectiveIsSettled
          ? l10n.settledBadgeLabel
          : l10n.returnRemainingLabel,
      primaryValue: arrangement.effectiveIsSettled
          ? CurrencyUtils.formatPaise(arrangement.totalReturnablePaise)
          : CurrencyUtils.formatPaise(arrangement.remainingPaise),
      rows: rows,
      qrPayload: config.includeQrCode
          ? 'VYV|BRW|$shortId|${arrangement.remainingPaise}'
          : null,
      footerNote: _nonEmptyOrNull(config.footerNote),
    );
  }

  static ThermalReceiptData buildEventSummaryReceipt({
    required String eventTitle,
    String? eventDate,
    required BudgetOverviewStats stats,
    int shagunMilaPaise = 0,
    int shagunDiyaPaise = 0,
    required FamilyProfile family,
    required ThermalPrinterConfig config,
    required AppLocalizations l10n,
  }) {
    final lang = l10n.locale.languageCode;
    final dateStr = eventDate != null && eventDate.isNotEmpty
        ? AppDateUtils.formatLocalizedDate(eventDate, lang)
        : AppDateUtils.formatLocalizedDate(
            AppDateUtils.getTodayIsoString(),
            lang,
          );

    final rows = <ReceiptLineItem>[
      if (shagunMilaPaise > 0)
        ReceiptLineItem(
          label: l10n.received,
          value: CurrencyUtils.formatPaise(shagunMilaPaise),
        ),
      if (shagunDiyaPaise > 0)
        ReceiptLineItem(
          label: l10n.given,
          value: CurrencyUtils.formatPaise(shagunDiyaPaise),
        ),
      if (stats.plannedBudgetPaise > 0)
        ReceiptLineItem(
          label: l10n.plannedBudgetLabel,
          value: CurrencyUtils.formatPaise(stats.plannedBudgetPaise),
        ),
      if (stats.totalVendorPendingPaise > 0)
        ReceiptLineItem(
          label: l10n.vendorPendingLabel,
          value: CurrencyUtils.formatPaise(stats.totalVendorPendingPaise),
        ),
      if (stats.totalBorrowRemainingPaise > 0)
        ReceiptLineItem(
          label: l10n.returnRemainingLabel,
          value: CurrencyUtils.formatPaise(stats.totalBorrowRemainingPaise),
        ),
    ];

    return ThermalReceiptData(
      docId: 'SUM-${DateTime.now().millisecondsSinceEpoch % 10000}',
      greeting: _nonEmptyOrNull(config.headerGreeting),
      familyHeader: _familyTitle(family),
      familySubline: _familySubline(family),
      title: l10n.budgetTabOverview,
      subtitle: dateStr,
      partyName: eventTitle,
      primaryLabel: l10n.totalPaidOutLabel,
      primaryValue: CurrencyUtils.formatPaise(stats.totalPaidPaise),
      rows: rows,
      qrPayload: null,
      footerNote: _nonEmptyOrNull(config.footerNote),
    );
  }

  static ThermalReceiptData buildTestReceipt({
    required FamilyProfile family,
    required ThermalPrinterConfig config,
    required AppLocalizations l10n,
  }) {
    return ThermalReceiptData(
      docId: 'TEST-01',
      greeting: _nonEmptyOrNull(config.headerGreeting),
      familyHeader: _familyTitle(family),
      familySubline: _familySubline(family),
      title: l10n.testPrintBtn,
      subtitle:
          '${config.paperWidthMm}mm • ${AppDateUtils.formatLocalizedDate(AppDateUtils.getTodayIsoString(), l10n.locale.languageCode)}',
      partyName: family.headOfFamily.isNotEmpty ? family.headOfFamily : 'व्यवहार',
      primaryLabel: l10n.cashAmount,
      primaryValue: '₹1,100',
      rows: [
        ReceiptLineItem(label: l10n.receiptModeShort, value: 'Cash / UPI'),
        ReceiptLineItem(label: l10n.receiptGiftShort, value: 'चांदी सिक्का'),
      ],
      qrPayload: config.includeQrCode ? 'VYV|TEST|58MM' : null,
      footerNote: _nonEmptyOrNull(config.footerNote),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Crisp Raster Image Renderer (Supports Hindi, Urdu, English, ₹ & QR)
  // ---------------------------------------------------------------------------

  /// Renders [receipt] as a crisp black-on-white PNG at [targetWidthPx]
  /// (`384` for 58mm, `576` for 80mm; use higher width e.g. `768`/`1152` for PDF/Share).
  static Future<Uint8List> renderReceiptPngBytes(
    ThermalReceiptData receipt, {
    int targetWidthPx = 384,
  }) async {
    final scale = targetWidthPx / 384.0;
    final width = targetWidthPx.toDouble();
    final padX = 16.0 * scale;
    final contentWidth = width - padX * 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Pre-lay-out text blocks so we know exact canvas height before painting.
    final blackPaint = Paint()
      ..color = const Color(0xFF000000)
      ..strokeWidth = 1.6 * scale;
    final softBgPaint = Paint()..color = const Color(0xFFF3F4F6);

    TextPainter makeTp(
      String text, {
      double size = 18,
      FontWeight weight = FontWeight.w500,
      TextAlign align = TextAlign.left,
      double? maxW,
    }) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: const Color(0xFF000000),
            fontSize: size * scale,
            fontWeight: weight,
            height: 1.28,
            fontFamily: 'Poppins',
            fontFamilyFallback: _receiptFontFallback,
          ),
        ),
        textAlign: align,
        textDirection: TextDirection.ltr,
      );
      tp.layout(maxWidth: maxW ?? contentWidth);
      return tp;
    }

    // Measure everything sequentially
    final commands = <void Function(Canvas, double)>[];
    var y = 16.0 * scale;

    void addTextBlock(
      String text, {
      double size = 18,
      FontWeight weight = FontWeight.w500,
      TextAlign align = TextAlign.center,
      double gapAfter = 4,
    }) {
      final tp = makeTp(text, size: size, weight: weight, align: align);
      final currentY = y;
      commands.add((c, _) {
        final dx = align == TextAlign.center
            ? padX + (contentWidth - tp.width) / 2
            : (align == TextAlign.right ? width - padX - tp.width : padX);
        tp.paint(c, Offset(dx, currentY));
      });
      y += tp.height + gapAfter * scale;
    }

    void addDashedRule({bool doubleLine = false}) {
      y += 4 * scale;
      final ruleY = y;
      commands.add((c, _) {
        if (doubleLine) {
          c.drawLine(
            Offset(padX, ruleY),
            Offset(width - padX, ruleY),
            blackPaint,
          );
          c.drawLine(
            Offset(padX, ruleY + 3.5 * scale),
            Offset(width - padX, ruleY + 3.5 * scale),
            blackPaint,
          );
        } else {
          final dashW = 6.0 * scale;
          final gapW = 4.0 * scale;
          var x = padX;
          while (x < width - padX) {
            final x2 = (x + dashW).clamp(padX, width - padX);
            c.drawLine(Offset(x, ruleY), Offset(x2, ruleY), blackPaint);
            x += dashW + gapW;
          }
        }
      });
      y += (doubleLine ? 12 : 8) * scale;
    }

    if (receipt.greeting != null && receipt.greeting!.isNotEmpty) {
      addTextBlock(receipt.greeting!, size: 15, weight: FontWeight.w600, gapAfter: 2);
    }
    addTextBlock(receipt.familyHeader, size: 23, weight: FontWeight.w800, gapAfter: 2);
    if (receipt.familySubline != null && receipt.familySubline!.isNotEmpty) {
      addTextBlock(receipt.familySubline!, size: 14, weight: FontWeight.w500, gapAfter: 4);
    }

    addDashedRule(doubleLine: true);

    addTextBlock(receipt.title, size: 19, weight: FontWeight.w800, gapAfter: 2);
    if (receipt.subtitle != null && receipt.subtitle!.isNotEmpty) {
      addTextBlock(receipt.subtitle!, size: 14, weight: FontWeight.w500, gapAfter: 4);
    }

    addDashedRule();

    if (receipt.partyName != null && receipt.partyName!.isNotEmpty) {
      addTextBlock(
        receipt.partyName!,
        size: 20,
        weight: FontWeight.w700,
        align: TextAlign.left,
        gapAfter: 2,
      );
      if (receipt.partySubline != null && receipt.partySubline!.isNotEmpty) {
        addTextBlock(
          receipt.partySubline!,
          size: 14.5,
          weight: FontWeight.w500,
          align: TextAlign.left,
          gapAfter: 6,
        );
      }
    }

    // Highlighted primary amount box
    final boxLabelTp = makeTp(
      receipt.primaryLabel,
      size: 15,
      weight: FontWeight.w600,
      maxW: contentWidth * 0.45,
    );
    final boxValTp = makeTp(
      receipt.primaryValue,
      size: 24,
      weight: FontWeight.w800,
      align: TextAlign.right,
      maxW: contentWidth * 0.55,
    );
    final boxHeight =
        (boxLabelTp.height > boxValTp.height ? boxLabelTp.height : boxValTp.height) +
            16 * scale;
    final boxTop = y;
    commands.add((c, _) {
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(padX, boxTop, contentWidth, boxHeight),
        Radius.circular(8 * scale),
      );
      c.drawRRect(rect, softBgPaint);
      c.drawRRect(
        rect,
        Paint()
          ..color = const Color(0xFF000000)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6 * scale,
      );
      boxLabelTp.paint(
        c,
        Offset(padX + 10 * scale, boxTop + (boxHeight - boxLabelTp.height) / 2),
      );
      boxValTp.paint(
        c,
        Offset(
          width - padX - 10 * scale - boxValTp.width,
          boxTop + (boxHeight - boxValTp.height) / 2,
        ),
      );
    });
    y += boxHeight + 10 * scale;

    // Compact detail rows
    for (final row in receipt.rows) {
      final labelTp = makeTp(
        row.label,
        size: 15.5,
        weight: row.emphasize ? FontWeight.w700 : FontWeight.w500,
        maxW: contentWidth * 0.44,
      );
      final valTp = makeTp(
        row.value,
        size: 15.5,
        weight: row.emphasize ? FontWeight.w800 : FontWeight.w600,
        align: TextAlign.right,
        maxW: contentWidth * 0.54,
      );
      final rowY = y;
      final rowH =
          labelTp.height > valTp.height ? labelTp.height : valTp.height;
      commands.add((c, _) {
        labelTp.paint(c, Offset(padX, rowY));
        valTp.paint(c, Offset(width - padX - valTp.width, rowY));
      });
      y += rowH + 6 * scale;
    }

    // Optional compact QR code
    if (receipt.qrPayload != null && receipt.qrPayload!.isNotEmpty) {
      y += 6 * scale;
      final qrSize = 116.0 * scale;
      final qrY = y;
      final qrPainter = QrPainter(
        data: receipt.qrPayload!,
        version: QrVersions.auto,
        gapless: true,
      );
      commands.add((c, _) {
        c.save();
        c.translate(padX + (contentWidth - qrSize) / 2, qrY);
        qrPainter.paint(c, Size(qrSize, qrSize));
        c.restore();
      });
      y += qrSize + 8 * scale;
    }

    if (receipt.footerNote != null && receipt.footerNote!.isNotEmpty) {
      addDashedRule();
      addTextBlock(receipt.footerNote!, size: 14.5, weight: FontWeight.w600, gapAfter: 2);
    }

    y += 14 * scale;
    final totalHeight = y.ceil();

    // Paint solid white background, then execute commands
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, totalHeight.toDouble()),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    for (final cmd in commands) {
      cmd(canvas, width);
    }

    final picture = recorder.endRecording();
    final uiImage = await picture.toImage(targetWidthPx, totalHeight);
    final byteData = await uiImage.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  // ---------------------------------------------------------------------------
  // 3. Pure Dart ESC/POS Raster Encoder (`GS v 0`)
  // ---------------------------------------------------------------------------

  /// Converts a rendered monochrome receipt PNG into ESC/POS raster bytes
  /// (`ESC @` + chunked `GS v 0` bitmap blocks + paper feed + cut).
  static List<int> encodeEscPosRaster(Uint8List pngBytes) {
    final decoded = img.decodePng(pngBytes);
    if (decoded == null) {
      throw StateError('Failed to decode receipt image for thermal encoding');
    }

    final width = decoded.width;
    final height = decoded.height;
    final bytesPerRow = (width + 7) ~/ 8;
    final xL = bytesPerRow & 0xFF;
    final xH = (bytesPerRow >> 8) & 0xFF;

    final out = <int>[
      0x1B, 0x40, // ESC @ : Initialize printer
      0x1B, 0x61, 0x01, // ESC a 1 : Center alignment
    ];

    // Send in 240-row strips so low-RAM Bluetooth thermal printer buffers never drop bytes.
    const stripMaxRows = 240;
    for (var startY = 0; startY < height; startY += stripMaxRows) {
      final rows = (startY + stripMaxRows <= height)
          ? stripMaxRows
          : (height - startY);
      final yL = rows & 0xFF;
      final yH = (rows >> 8) & 0xFF;

      out.addAll([0x1D, 0x76, 0x30, 0x00, xL, xH, yL, yH]);

      for (var row = 0; row < rows; row++) {
        final py = startY + row;
        for (var byteX = 0; byteX < bytesPerRow; byteX++) {
          var byteVal = 0;
          for (var bit = 0; bit < 8; bit++) {
            final px = byteX * 8 + bit;
            if (px < width) {
              final pixel = decoded.getPixel(px, py);
              final lum = img.getLuminance(pixel);
              if (lum < 165) {
                byteVal |= (1 << (7 - bit));
              }
            }
          }
          out.add(byteVal);
        }
      }
    }

    // Feed 3 lines & partial cut (safe even on printers without auto-cutter)
    out.addAll([
      0x1B, 0x64, 0x03, // ESC d 3 : Feed 3 lines
      0x1D, 0x56, 0x42, 0x00, // GS V 66 0 : Feed & partial cut
    ]);
    return out;
  }

  // ---------------------------------------------------------------------------
  // 4. 58mm / 80mm Roll PDF Builder (Cross-Platform Print & Save PDF)
  // ---------------------------------------------------------------------------

  static Future<Uint8List> generateRollPdfBytes(
    ThermalReceiptData receipt, {
    int paperWidthMm = 58,
  }) async {
    final renderPx = paperWidthMm >= 80 ? 1152 : 768; // High-DPI 2x
    final pngBytes = await renderReceiptPngBytes(
      receipt,
      targetWidthPx: renderPx,
    );
    final decoded = img.decodePng(pngBytes);
    final aspect = decoded != null ? (decoded.height / decoded.width) : 1.6;
    final pageWidthPt = paperWidthMm * PdfPageFormat.mm;
    final pageHeightPt = (pageWidthPt * aspect).clamp(
      60 * PdfPageFormat.mm,
      1200 * PdfPageFormat.mm,
    );

    final doc = pw.Document(title: '${receipt.familyHeader} - ${receipt.title}');
    final pdfImage = pw.MemoryImage(pngBytes);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(pageWidthPt, pageHeightPt, marginAll: 0),
        build: (_) => pw.Center(
          child: pw.Image(pdfImage, fit: pw.BoxFit.contain),
        ),
      ),
    );

    return doc.save();
  }

  // ---------------------------------------------------------------------------
  // 5. Device Output Actions (Bluetooth, Print PDF, Save PDF, Share Image/PDF)
  // ---------------------------------------------------------------------------

  static bool get supportsBluetoothThermal =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows;

  static Future<List<PairedThermalDevice>> getPairedPrinters() async {
    if (!supportsBluetoothThermal) return const [];
    try {
      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      if (!granted) return const [];
      final btOn = await PrintBluetoothThermal.bluetoothEnabled;
      if (!btOn) return const [];
      final paired = await PrintBluetoothThermal.pairedBluetooths;
      return paired
          .map((d) => PairedThermalDevice(name: d.name, macAddress: d.macAdress))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<ThermalPrintOutcome> printToThermalBluetooth({
    required ThermalReceiptData receipt,
    required ThermalPrinterConfig config,
    required AppLocalizations l10n,
  }) async {
    if (!supportsBluetoothThermal) {
      return ThermalPrintOutcome(success: false, message: l10n.printFailedMsg);
    }
    if (!config.hasSavedPrinter) {
      return ThermalPrintOutcome(success: false, message: l10n.noPrinterSelected);
    }
    try {
      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      final btOn = await PrintBluetoothThermal.bluetoothEnabled;
      if (!granted || !btOn) {
        return ThermalPrintOutcome(
          success: false,
          message: l10n.printerBluetoothOffHint,
        );
      }

      var connected = await PrintBluetoothThermal.connectionStatus;
      if (!connected) {
        connected = await PrintBluetoothThermal.connect(
          macPrinterAddress: config.savedPrinterMac!,
        );
      }
      if (!connected) {
        return ThermalPrintOutcome(success: false, message: l10n.printFailedMsg);
      }

      final pngBytes = await renderReceiptPngBytes(
        receipt,
        targetWidthPx: config.pixelWidth,
      );
      final escBytes = encodeEscPosRaster(pngBytes);
      final ok = await PrintBluetoothThermal.writeBytes(escBytes);
      return ThermalPrintOutcome(
        success: ok,
        message: ok ? l10n.printSuccessMsg : l10n.printFailedMsg,
      );
    } catch (_) {
      return ThermalPrintOutcome(success: false, message: l10n.printFailedMsg);
    }
  }

  static Future<void> printRollPdf({
    required ThermalReceiptData receipt,
    required int paperWidthMm,
  }) async {
    final pdfBytes = await generateRollPdfBytes(
      receipt,
      paperWidthMm: paperWidthMm,
    );
    await Printing.layoutPdf(
      name: 'vyavahaar_${receipt.docId}.pdf',
      onLayout: (_) async => pdfBytes,
    );
  }

  /// Opens native Save dialog (`ACTION_CREATE_DOCUMENT` on Android / native
  /// file dialog on Desktop) and returns saved path/name, or `null` if cancelled.
  static Future<String?> saveRollPdf({
    required ThermalReceiptData receipt,
    required int paperWidthMm,
    required String dialogTitle,
  }) async {
    final pdfBytes = await generateRollPdfBytes(
      receipt,
      paperWidthMm: paperWidthMm,
    );
    final fileName = 'vyavahaar_${receipt.docId}.pdf';

    final savedPath = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: pdfBytes,
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
    );

    if (savedPath != null &&
        (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
      await File(savedPath).writeAsBytes(pdfBytes, flush: true);
    }
    return savedPath;
  }

  static Future<void> shareReceiptImage({
    required ThermalReceiptData receipt,
    int paperWidthMm = 58,
  }) async {
    final pngBytes = await renderReceiptPngBytes(
      receipt,
      targetWidthPx: paperWidthMm >= 80 ? 1152 : 768,
    );
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'vyavahaar_${receipt.docId}.png'));
    await file.writeAsBytes(pngBytes, flush: true);
    await DesktopShareHelper.shareOrSaveFile(
      file,
      dialogTitle: 'Save Receipt Image',
      text: '${receipt.familyHeader} • ${receipt.title} (${receipt.primaryValue})',
    );
  }

  static Future<void> shareRollPdf({
    required ThermalReceiptData receipt,
    int paperWidthMm = 58,
  }) async {
    final pdfBytes = await generateRollPdfBytes(
      receipt,
      paperWidthMm: paperWidthMm,
    );
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'vyavahaar_${receipt.docId}.pdf'));
    await file.writeAsBytes(pdfBytes, flush: true);
    await DesktopShareHelper.shareOrSaveFile(
      file,
      dialogTitle: 'Save Receipt PDF',
      text: '${receipt.familyHeader} • ${receipt.title}',
    );
  }

  // ---------------------------------------------------------------------------
  // Private Formatting Helpers
  // ---------------------------------------------------------------------------

  static String _shortId(String id, String prefix) {
    final clean = id.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (clean.length <= 6) return '$prefix-${clean.toUpperCase()}';
    return '$prefix-${clean.substring(clean.length - 5).toUpperCase()}';
  }

  static String _familyTitle(FamilyProfile family) {
    if (family.familyName.trim().isNotEmpty) return family.familyName.trim();
    if (family.headOfFamily.trim().isNotEmpty) return family.headOfFamily.trim();
    return 'व्यवहार';
  }

  static String? _familySubline(FamilyProfile family) {
    final place = _nonEmptyOrNull(family.nativePlace) ??
        _nonEmptyOrNull(family.currentCity);
    final parts = [
      if (place != null) place,
      if (family.primaryPhone.trim().isNotEmpty) family.primaryPhone.trim(),
    ];
    return parts.isEmpty ? null : parts.join(' • ');
  }

  static String? _nonEmptyOrNull(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static String _localizedTxType(TransactionType type, AppLocalizations l10n) {
    return switch (type) {
      TransactionType.cash => l10n.cash,
      TransactionType.item => l10n.giftItem,
      TransactionType.cashAndItem => l10n.cashAndItem,
    };
  }
}
