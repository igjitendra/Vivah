import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:vyavahaar/src/app/app_providers.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/data/repositories/settings_repository.dart';
import 'package:vyavahaar/src/domain/entities/entities.dart';
import 'package:vyavahaar/src/domain/enums/transaction_enums.dart';
import 'package:vyavahaar/src/features/budget/domain/budget_models.dart';
import 'package:vyavahaar/src/features/printing/domain/thermal_printer_config.dart';
import 'package:vyavahaar/src/features/printing/presentation/thermal_print_sheet.dart';
import 'package:vyavahaar/src/features/printing/services/thermal_receipt_service.dart';

class _MemorySettingsRepo implements SettingsRepository {
  final Map<String, String> _store = {};

  @override
  Future<void> addCustomEventType(String newType) async {}

  @override
  Future<Map<String, String>> getAllSettings() async => Map.of(_store);

  @override
  Future<List<String>> getCustomEventTypes() async => const [];

  @override
  Future<String?> getSetting(String key) async => _store[key];

  @override
  Future<void> removeCustomEventType(String typeToDelete) async {}

  @override
  Future<void> setSetting(String key, String value) async {
    _store[key] = value;
  }

  @override
  Stream<List<String>> watchCustomEventTypes() => Stream.value(const []);

  @override
  Stream<String?> watchSetting(String key) => Stream.value(_store[key]);
}

void main() {
  group('ThermalPrinterConfig & Receipt Service Tests', () {
    test('config roundtrips JSON and switches 58mm/80mm widths', () {
      const cfg = ThermalPrinterConfig(
        paperWidthMm: 80,
        savedPrinterName: 'XPrinter-80',
        savedPrinterMac: '66:02:BD:06:18:7B',
        headerGreeting: '|| श्री गणेशाय नमः ||',
        includeQrCode: true,
        showRunningBalance: true,
      );
      expect(cfg.pixelWidth, 576);
      expect(cfg.hasSavedPrinter, true);

      final parsed = ThermalPrinterConfig.fromJsonString(cfg.toJsonString());
      expect(parsed.paperWidthMm, 80);
      expect(parsed.savedPrinterName, 'XPrinter-80');
      expect(parsed.savedPrinterMac, '66:02:BD:06:18:7B');
      expect(parsed.headerGreeting, '|| श्री गणेशाय नमः ||');
      expect(parsed.showRunningBalance, true);
    });

    test('smart receipt builders omit blank optional fields and respect privacy toggles', () {
      final now = DateTime(2026, 11, 29);
      final l10n = AppLocalizations(const Locale('hi'));
      final entry = TransactionEntry(
        id: 'ent_abc12345',
        personId: 'p1',
        direction: TransactionDirection.received,
        transactionType: TransactionType.cash,
        amountPaise: 510000, // ₹5,100
        transactionDate: '2026-11-29',
        createdAt: now,
        updatedAt: now,
      );

      final minimal = ThermalReceiptService.buildShagunReceipt(
        entry: entry,
        person: Person(
          id: 'p1',
          fullName: 'महेश शर्मा',
          createdAt: now,
          updatedAt: now,
        ),
        event: null,
        family: const FamilyProfile(familyName: 'Jitendra Pal'),
        config: const ThermalPrinterConfig(
          includeQrCode: false,
          showRunningBalance: false,
        ),
        l10n: l10n,
        personNetBalancePaise: 1110000,
      );

      expect(minimal.greeting, isNull);
      expect(minimal.footerNote, isNull);
      expect(minimal.qrPayload, isNull);
      // Only mode row present — no event, no gift, no running balance
      expect(minimal.rows.length, 1);
      expect(minimal.primaryValue, '₹5,100');

      final withBalanceAndQr = ThermalReceiptService.buildShagunReceipt(
        entry: entry,
        person: Person(
          id: 'p1',
          fullName: 'महेश शर्मा',
          createdAt: now,
          updatedAt: now,
        ),
        event: null,
        family: const FamilyProfile(familyName: 'Jitendra Pal'),
        config: const ThermalPrinterConfig(
          includeQrCode: true,
          showRunningBalance: true,
        ),
        l10n: l10n,
        personNetBalancePaise: 1110000,
      );
      expect(withBalanceAndQr.qrPayload, isNotNull);
      expect(withBalanceAndQr.rows.length, 2);
    });

    testWidgets('renders receipt PNG, encodes ESC/POS raster bytes, and generates 58mm PDF', (tester) async {
      final now = DateTime(2026, 11, 29);
      final l10n = AppLocalizations(const Locale('hi'));
      final receipt = ThermalReceiptService.buildExpenseReceipt(
        expense: BudgetExpense(
          id: 'exp_99887',
          eventId: 'ev1',
          vendorName: 'रामू हलवाई',
          title: 'मिठाई बुकिंग',
          agreedAmountPaise: 8000000,
          paidAmountPaise: 2500000,
          paymentMode: 'upi',
          upiApp: 'PhonePe',
          expenseDate: '2026-11-29',
          createdAt: now,
          updatedAt: now,
        ),
        family: const FamilyProfile(familyName: 'Jitendra Pal'),
        config: const ThermalPrinterConfig(paperWidthMm: 58, includeQrCode: true),
        l10n: l10n,
      );

      late Uint8List pngBytes;
      late List<int> escBytes;
      late Uint8List pdfBytes;
      await tester.runAsync(() async {
        pngBytes = await ThermalReceiptService.renderReceiptPngBytes(
          receipt,
          targetWidthPx: 384,
        );
        escBytes = ThermalReceiptService.encodeEscPosRaster(pngBytes);
        pdfBytes = await ThermalReceiptService.generateRollPdfBytes(
          receipt,
          paperWidthMm: 58,
        );
      });

      final decoded = img.decodePng(pngBytes);
      expect(decoded, isNotNull);
      expect(decoded!.width, 384);
      expect(decoded.height, greaterThan(100));

      expect(escBytes.take(2).toList(), [0x1B, 0x40]); // ESC @
      expect(escBytes.sublist(escBytes.length - 4), [0x1D, 0x56, 0x42, 0x00]); // GS V 66 0

      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');
    });

    testWidgets('ThermalPrintSheet renders preview and Print/Save/Share actions cleanly', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const receipt = ThermalReceiptData(
        docId: 'SHG-12345',
        familyHeader: 'Jitendra Pal',
        title: 'Received',
        subtitle: 'Slip: #SHG-12345 • 29 Nov 2026',
        partyName: 'Mahesh Sharma',
        primaryLabel: 'Received',
        primaryValue: '₹5,100',
        rows: [ReceiptLineItem(label: 'Mode', value: 'Cash')],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            settingsRepositoryProvider.overrideWithValue(_MemorySettingsRepo()),
          ],
          child: MaterialApp(
            locale: const Locale('en'),
            theme: AppTheme.lightTheme,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('hi'), Locale('en'), Locale('ur')],
            home: const Scaffold(
              body: ThermalPrintSheet(receipt: receipt),
            ),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
      await tester.pump();

      expect(find.text('Thermal Print'), findsOneWidget);
      expect(find.text('Print PDF'), findsOneWidget);
      expect(find.text('Save PDF'), findsOneWidget);
      expect(find.text('Share Image'), findsOneWidget);
      expect(find.text('Share PDF'), findsOneWidget);
      expect(find.text('58mm'), findsOneWidget);
      expect(find.text('80mm'), findsOneWidget);
    });
  });
}
