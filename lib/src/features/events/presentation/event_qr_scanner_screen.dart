import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../app/app_providers.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/services/event_qr_service.dart';
import '../../../core/services/profile_qr_service.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/app_nav_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../domain/entities/entities.dart';
import '../../../domain/enums/transaction_enums.dart';
import '../../../shared/widgets/express_button.dart';

/// Offline Camera + Gallery QR Scanner screen for adding shared Vyavahaar events.
class EventQrScannerScreen extends ConsumerStatefulWidget {
  const EventQrScannerScreen({super.key});

  @override
  ConsumerState<EventQrScannerScreen> createState() => _EventQrScannerScreenState();
}

class _EventQrScannerScreenState extends ConsumerState<EventQrScannerScreen> {
  late final MobileScannerController _controller;
  bool _isProcessingScan = false;
  bool _isZoomed = false;
  DateTime? _lastInvalidToastAt;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleZoom() async {
    final nextZoom = !_isZoomed;
    setState(() => _isZoomed = nextZoom);
    try {
      await _controller.setZoomScale(nextZoom ? 0.55 : 0.0);
    } catch (_) {}
  }

  Future<void> _openTypeCodeSheet() async {
    if (_isProcessingScan || !mounted) return;
    final submitted = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: AppSemanticColors.of(context).cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _TypeQrCodeSheet(),
    );

    if (submitted != null && submitted.isNotEmpty && mounted) {
      await _processRawQrString(submitted);
    }
  }

  Future<void> _handleBarcodeCapture(BarcodeCapture capture) async {
    if (_isProcessingScan || !mounted) return;
    final rawValue = capture.barcodes
        .map((b) => b.rawValue)
        .firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => null);
    if (rawValue == null) return;

    await _processRawQrString(rawValue);
  }

  Future<void> _pickAndAnalyzeGalleryImage() async {
    if (_isProcessingScan || !mounted) return;
    setState(() => _isProcessingScan = true);

    try {
      final picked = await FilePicker.platform.pickFiles(type: FileType.image);
      final path = picked?.files.singleOrNull?.path;
      if (path == null || path.isEmpty) {
        if (mounted) setState(() => _isProcessingScan = false);
        return;
      }

      final capture = await _controller.analyzeImage(path);
      final rawValue = capture?.barcodes
          .map((b) => b.rawValue)
          .firstWhere((v) => v != null && v.trim().isNotEmpty, orElse: () => null);

      if (rawValue == null) {
        if (mounted) {
          _showInvalidQrFeedback();
          setState(() => _isProcessingScan = false);
        }
        return;
      }

      await _processRawQrString(rawValue, alreadyLocked: true);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.l10n.errorGeneric}: $err')),
        );
        setState(() => _isProcessingScan = false);
      }
    }
  }

  Future<void> _processRawQrString(String rawValue, {bool alreadyLocked = false}) async {
    if (!alreadyLocked) {
      if (_isProcessingScan) return;
      _isProcessingScan = true;
    }

    final decoded = ProfileQrService.decodeAny(rawValue);
    if (decoded == null) {
      _showInvalidQrFeedback();
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (mounted) {
        setState(() => _isProcessingScan = false);
      } else {
        _isProcessingScan = false;
      }
      return;
    }

    // Pause live camera while user reviews the preview sheet
    try {
      await _controller.stop();
    } catch (_) {}

    if (!mounted) return;

    switch (decoded) {
      case VyavahaarDecodedEvent(:final payload):
        final existingEvents = ref.read(activeEventsListProvider).value ?? const <Event>[];
        final isDuplicate = existingEvents.any(
          (e) =>
              e.title.trim().toLowerCase() == payload.title.trim().toLowerCase() &&
              e.eventDate.trim() == payload.eventDate.trim(),
        );

        final createdEvent = await showModalBottomSheet<Event?>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _ScannedEventPreviewSheet(
            payload: payload,
            isDuplicate: isDuplicate,
          ),
        );

        if (!mounted) return;
        if (createdEvent != null) {
          ref.invalidate(activeEventsListProvider);
          ref.invalidate(dashboardSummaryProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.eventAddedFromQrSuccess),
              backgroundColor: AppSemanticColors.of(context).mila,
            ),
          );
          context.pushReplacement('/event/${createdEvent.id}');
          return;
        }
        break;

      case VyavahaarDecodedPerson(:final payload):
        final existingPeople = ref.read(activePeopleListProvider).value ?? const <Person>[];
        final dup = ref.read(peopleRepositoryProvider).detectDuplicate(
              ContactDraft(
                id: 'qr_dup_check',
                name: payload.fullName,
                phones: [
                  if (payload.phoneNumber != null) payload.phoneNumber!,
                  ...payload.secondaryPhones,
                ],
                emails: payload.emails,
              ),
              existingPeople,
            );

        final createdPerson = await showModalBottomSheet<Person?>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _ScannedPersonPreviewSheet(
            payload: payload,
            isDuplicate: dup.isDuplicate,
          ),
        );

        if (!mounted) return;
        if (createdPerson != null) {
          ref.invalidate(activePeopleListProvider);
          ref.invalidate(dashboardSummaryProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.relativeAddedFromQrSuccess),
              backgroundColor: AppSemanticColors.of(context).mila,
            ),
          );
          context.pushReplacement('/person/${createdPerson.id}');
          return;
        }
        break;

      case VyavahaarDecodedFamily(:final payload):
        final importedOk = await showModalBottomSheet<bool>(
          context: context,
          useRootNavigator: true,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (_) => _ScannedFamilyPreviewSheet(payload: payload),
        );

        if (!mounted) return;
        if (importedOk == true) {
          ref.invalidate(activeFamiliesListProvider);
          ref.invalidate(activePeopleListProvider);
          ref.invalidate(dashboardSummaryProvider);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(context.l10n.familyAddedFromQrSuccess),
              backgroundColor: AppSemanticColors.of(context).mila,
            ),
          );
          AppNavUtils.safePop(context, true);
          return;
        }
        break;
    }

    // User dismissed preview sheet -> resume scanning
    _isProcessingScan = false;
    try {
      await _controller.start();
    } catch (_) {}
  }

  void _showInvalidQrFeedback() {
    if (!mounted) return;
    final now = DateTime.now();
    if (_lastInvalidToastAt != null &&
        now.difference(_lastInvalidToastAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastInvalidToastAt = now;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.invalidVyavahaarQr),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleFor(
        topBackground: Colors.black,
        bottomBackground: Colors.black,
      ),
      child: Scaffold(
        backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Live Camera Viewfinder
          MobileScanner(
            controller: _controller,
            tapToFocus: true,
            onDetect: _handleBarcodeCapture,
            errorBuilder: (ctx, error) => _CameraErrorFallback(
              error: error,
              semantic: semantic,
              l10n: l10n,
              onPickFromGallery: _pickAndAnalyzeGalleryImage,
              onRetryCamera: () => _controller.start(),
            ),
          ),

          // Viewfinder Cutout Overlay
          IgnorePointer(
            child: CustomPaint(
              painter: _ScannerOverlayPainter(
                frameColor: semantic.heroHighlight,
                scrimColor: Colors.black.withValues(alpha: 0.56),
              ),
            ),
          ),

          // Minimal Top Header Bar (Clean `< Scan` style)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: l10n.close,
                      onPressed: () => AppNavUtils.safePop(context),
                      icon: const Icon(
                        Icons.chevron_left_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Expanded(
                      child: Text(
                        l10n.tr('Scan', 'स्कैन करें', 'اسکین'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.2,
                        ),
                      ),
                    ),
                    _ScannerCircleButton(
                      icon: Icons.cameraswitch_outlined,
                      tooltip: l10n.tr('Switch Camera', 'कैमरा बदलें', 'کیمرہ بدلیں'),
                      color: Colors.white,
                      bgColor: Colors.white.withValues(alpha: 0.14),
                      borderColor: Colors.white.withValues(alpha: 0.2),
                      onTap: () => _controller.switchCamera(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Sleek 4-Control Dark Bottom Dock (Gallery / Type code / Torch / Zoom)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                16,
                18,
                16,
                MediaQuery.of(context).padding.bottom + 20,
              ),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.88),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
                border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                ),
              ),
              child: ValueListenableBuilder<MobileScannerState>(
                valueListenable: _controller,
                builder: (context, state, _) {
                  final torchOn = state.torchState == TorchState.on;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _ScannerDockAction(
                        icon: Icons.photo_library_outlined,
                        label: l10n.tr('Gallery', 'गैलरी', 'گیلری'),
                        isActive: _isProcessingScan,
                        activeColor: theme.colorScheme.primary,
                        onTap: _pickAndAnalyzeGalleryImage,
                      ),
                      _ScannerDockAction(
                        icon: Icons.keyboard_outlined,
                        label: l10n.tr('Type code', 'कोड लिखें', 'کوڈ لکھیں'),
                        isActive: false,
                        activeColor: theme.colorScheme.primary,
                        onTap: _openTypeCodeSheet,
                      ),
                      _ScannerDockAction(
                        icon: torchOn
                            ? Icons.flashlight_on_rounded
                            : Icons.flashlight_off_outlined,
                        label: l10n.tr('Torch', 'टॉर्च', 'ٹارچ'),
                        isActive: torchOn,
                        activeColor: theme.colorScheme.primary,
                        onTap: () => _controller.toggleTorch(),
                      ),
                      _ScannerDockAction(
                        icon: Icons.zoom_in_rounded,
                        textBadge: _isZoomed ? '2×' : '1×',
                        label: l10n.tr('Zoom', 'ज़ूम', 'زوم'),
                        isActive: _isZoomed,
                        activeColor: theme.colorScheme.primary,
                        onTap: _toggleZoom,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _TypeQrCodeSheet extends StatefulWidget {
  const _TypeQrCodeSheet();

  @override
  State<_TypeQrCodeSheet> createState() => _TypeQrCodeSheetState();
}

class _TypeQrCodeSheetState extends State<_TypeQrCodeSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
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
            Text(
              l10n.tr('Type or Paste QR Code', 'QR कोड दर्ज या पेस्ट करें', 'QR کوڈ ٹائپ یا پیسٹ کریں'),
              style: TextStyle(
                color: semantic.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.tr(
                'Paste a Vyavahaar Event, Relative, or Family QR text link below.',
                'नीचे व्यवहार कार्यक्रम, रिश्तेदार या परिवार का QR कोड टेक्स्ट पेस्ट करें।',
                'نیچے ویوہار تقریب یا خاندانی QR ٹیکسٹ پیسٹ کریں۔',
              ),
              style: TextStyle(color: semantic.textSecondary, fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                hintText: 'vyavahaar://...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(_controller.text.trim()),
              style: FilledButton.styleFrom(
                backgroundColor: semantic.primary,
                foregroundColor: semantic.onVibrant,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.qr_code_rounded, size: 19),
              label: Text(l10n.tr('Decode QR', 'QR पढ़ें', 'QR پڑھیں')),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerDockAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? textBadge;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  const _ScannerDockAction({
    required this.icon,
    required this.label,
    this.textBadge,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: isActive
                  ? activeColor.withValues(alpha: 0.28)
                  : Colors.white.withValues(alpha: 0.14),
              shape: BoxShape.circle,
              border: Border.all(
                color: isActive
                    ? activeColor
                    : Colors.white.withValues(alpha: 0.14),
              ),
            ),
            child: Center(
              child: textBadge != null
                  ? Text(
                      textBadge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : Icon(
                      icon,
                      color: isActive ? activeColor : Colors.white,
                      size: 22,
                    ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerCircleButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _ScannerCircleButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        shape: CircleBorder(side: BorderSide(color: borderColor)),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _CameraErrorFallback extends StatelessWidget {
  final MobileScannerException error;
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final VoidCallback onPickFromGallery;
  final VoidCallback onRetryCamera;

  const _CameraErrorFallback({
    required this.error,
    required this.semantic,
    required this.l10n,
    required this.onPickFromGallery,
    required this.onRetryCamera,
  });

  @override
  Widget build(BuildContext context) {
    final isPermissionDenied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: semantic.cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: semantic.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isPermissionDenied ? Icons.no_photography_outlined : Icons.videocam_off_outlined,
                size: 48,
                color: semantic.warning,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                isPermissionDenied
                    ? l10n.tr(
                        'Camera permission is required to scan QR codes.',
                        'QR स्कैन करने के लिए कैमरा अनुमति आवश्यक है।',
                        'QR اسکین کرنے کے لیے کیمرے کی اجازت درکار ہے۔',
                      )
                    : l10n.tr(
                        'Could not start camera preview.',
                        'कैमरा शुरू नहीं हो सका।',
                        'کیمرہ شروع نہیں ہو سکا۔',
                      ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: semantic.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l10n.tr(
                  'You can allow Camera in App Settings or choose a QR image from Gallery below.',
                  'आप ऐप सेटिंग्स में कैमरा अनुमति दे सकते हैं या नीचे गैलरी से QR फोटो चुन सकते हैं।',
                  'آپ ایپ کی ترتیبات میں کیمرے کی اجازت دے سکتے ہیں یا نیچے گیلری سے QR تصویر منتخب کر سکتے ہیں۔',
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: semantic.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: AppSpacing.md),
              ExpressButton(
                label: l10n.scanFromGallery,
                icon: Icons.photo_library_outlined,
                expand: true,
                onPressed: onPickFromGallery,
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton.icon(
                onPressed: onRetryCamera,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.retryCamera),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  final Color frameColor;
  final Color scrimColor;

  _ScannerOverlayPainter({
    required this.frameColor,
    required this.scrimColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cutoutSize = (size.shortestSide * 0.68).clamp(210.0, 300.0);
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.45),
      width: cutoutSize,
      height: cutoutSize,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(20));

    final backgroundPath = Path()..addRect(Offset.zero & size);
    final cutoutPath = Path()..addRRect(rrect);
    final scrimPath = Path.combine(PathOperation.difference, backgroundPath, cutoutPath);

    canvas.drawPath(scrimPath, Paint()..color = scrimColor);

    final cornerPaint = Paint()
      ..color = frameColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    const cornerLen = 28.0;
    const r = 20.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.top + cornerLen)
        ..lineTo(rect.left, rect.top + r)
        ..quadraticBezierTo(rect.left, rect.top, rect.left + r, rect.top)
        ..lineTo(rect.left + cornerLen, rect.top),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - cornerLen, rect.top)
        ..lineTo(rect.right - r, rect.top)
        ..quadraticBezierTo(rect.right, rect.top, rect.right, rect.top + r)
        ..lineTo(rect.right, rect.top + cornerLen),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(rect.left, rect.bottom - cornerLen)
        ..lineTo(rect.left, rect.bottom - r)
        ..quadraticBezierTo(rect.left, rect.bottom, rect.left + r, rect.bottom)
        ..lineTo(rect.left + cornerLen, rect.bottom),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(rect.right - cornerLen, rect.bottom)
        ..lineTo(rect.right - r, rect.bottom)
        ..quadraticBezierTo(rect.right, rect.bottom, rect.right, rect.bottom - r)
        ..lineTo(rect.right, rect.bottom - cornerLen),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerOverlayPainter oldDelegate) {
    return oldDelegate.frameColor != frameColor || oldDelegate.scrimColor != scrimColor;
  }
}

class _ScannedEventPreviewSheet extends ConsumerStatefulWidget {
  final EventQrPayload payload;
  final bool isDuplicate;

  const _ScannedEventPreviewSheet({
    required this.payload,
    required this.isDuplicate,
  });

  @override
  ConsumerState<_ScannedEventPreviewSheet> createState() => _ScannedEventPreviewSheetState();
}

class _ScannedEventPreviewSheetState extends ConsumerState<_ScannedEventPreviewSheet> {
  late final TextEditingController _hostController;
  EventScope _scope = EventScope.relative;
  bool _addReminder = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _hostController = TextEditingController(text: widget.payload.hostName ?? '');
  }

  @override
  void dispose() {
    _hostController.dispose();
    super.dispose();
  }

  Future<void> _saveImportedEvent() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final newEvent = widget.payload.toNewEvent(
        scope: _scope,
        overrideHostName: _hostController.text.trim(),
        addReminder: _addReminder,
      );
      await ref.read(eventsRepositoryProvider).createEvent(newEvent);
      if (mounted) {
        Navigator.of(context).pop(newEvent);
      }
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.l10n.errorGeneric}: $err')),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final p = widget.payload;
    final formattedDate = AppDateUtils.formatLocalizedDate(
      p.eventDate,
      l10n.locale.languageCode,
    );
    final locationText = [
      if (p.venue != null) p.venue!,
      if (p.villageCity != null) p.villageCity!,
    ].join(', ');

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: semantic.cardBorder)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: semantic.cardBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: semantic.milaContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.event_available_rounded, color: semantic.mila, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.qrEventPreview,
                          style: TextStyle(
                            color: semantic.mila,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          p.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: semantic.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSpacing.md),

              if (widget.isDuplicate) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.warningContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: semantic.warning.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: semantic.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.duplicateEventWarning,
                          style: TextStyle(
                            color: semantic.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],

              // Summary Details Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: semantic.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PreviewInfoRow(
                      icon: Icons.category_outlined,
                      label: l10n.eventTypeLabel(
                        p.eventType,
                        customCategory: p.category,
                      ),
                      semantic: semantic,
                    ),
                    const SizedBox(height: 8),
                    _PreviewInfoRow(
                      icon: Icons.calendar_today_outlined,
                      label: [
                        if (p.endDate != null && p.endDate!.isNotEmpty && p.endDate != p.eventDate)
                          '$formattedDate — ${AppDateUtils.formatLocalizedDate(p.endDate!, l10n.locale.languageCode)}'
                        else
                          formattedDate,
                        if (p.startTime != null && p.startTime!.isNotEmpty) p.startTime!,
                      ].join(' • '),
                      semantic: semantic,
                    ),
                    if (locationText.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _PreviewInfoRow(
                        icon: Icons.location_on_outlined,
                        label: locationText,
                        semantic: semantic,
                      ),
                    ],
                    if (p.notes != null) ...[
                      const SizedBox(height: 8),
                      _PreviewInfoRow(
                        icon: Icons.notes_rounded,
                        label: p.notes!,
                        semantic: semantic,
                      ),
                    ],
                    if (p.functions.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: p.functions
                            .map(
                              (fn) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: semantic.cardSubtleBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: semantic.cardBorder),
                                ),
                                child: Text(
                                  [
                                    fn.title,
                                    if (fn.functionDate.isNotEmpty) fn.functionDate,
                                    if (fn.startTime != null && fn.startTime!.isNotEmpty) fn.startTime!,
                                  ].join(' • '),
                                  style: TextStyle(
                                    color: semantic.textPrimary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: AppSpacing.md),

              // Event Scope Selector
              Row(
                children: [
                  Expanded(
                    child: _ScopeOptionChip(
                      label: l10n.relativeEvent,
                      subtitle: l10n.relativeEventSubtitle,
                      selected: _scope == EventScope.relative,
                      semantic: semantic,
                      onTap: () => setState(() => _scope = EventScope.relative),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _ScopeOptionChip(
                      label: l10n.ownFamilyEvent,
                      subtitle: l10n.ownFamilyEventSubtitle,
                      selected: _scope == EventScope.ownFamily,
                      semantic: semantic,
                      onTap: () => setState(() => _scope = EventScope.ownFamily),
                    ),
                  ),
                ],
              ),

              if (_scope == EventScope.relative) ...[
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: _hostController,
                  decoration: InputDecoration(
                    labelText: l10n.hostNameLabel,
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    filled: true,
                    fillColor: semantic.cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: semantic.cardBorder),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.xs),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _addReminder,
                activeColor: semantic.primary,
                onChanged: (val) => setState(() => _addReminder = val),
                title: Text(
                  l10n.saveQrReminderToggle,
                  style: TextStyle(
                    color: semantic.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.sm),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(null),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: semantic.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: ExpressButton(
                      label: l10n.addEventFromQr,
                      icon: Icons.add_task_rounded,
                      isLoading: _isSaving,
                      onPressed: _saveImportedEvent,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppSemanticColors semantic;

  const _PreviewInfoRow({
    required this.icon,
    required this.label,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: semantic.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: semantic.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _ScopeOptionChip extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _ScopeOptionChip({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: selected ? semantic.primary.withValues(alpha: 0.12) : semantic.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? semantic.primary : semantic.cardBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  size: 16,
                  color: selected ? semantic.primary : semantic.textSecondary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? semantic.primary : semantic.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: semantic.textSecondary,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannedPersonPreviewSheet extends ConsumerStatefulWidget {
  final PersonQrPayload payload;
  final bool isDuplicate;

  const _ScannedPersonPreviewSheet({
    required this.payload,
    required this.isDuplicate,
  });

  @override
  ConsumerState<_ScannedPersonPreviewSheet> createState() => _ScannedPersonPreviewSheetState();
}

class _ScannedPersonPreviewSheetState extends ConsumerState<_ScannedPersonPreviewSheet> {
  late final TextEditingController _relationController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _relationController = TextEditingController(text: widget.payload.relationshipLabel ?? '');
  }

  @override
  void dispose() {
    _relationController.dispose();
    super.dispose();
  }

  Future<void> _saveRelative() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final person = widget.payload.toNewPerson(
        overrideRelationship: _relationController.text.trim(),
      );
      await ref.read(peopleRepositoryProvider).createPerson(person);
      if (mounted) Navigator.of(context).pop(person);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.l10n.errorGeneric}: $err')),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final p = widget.payload;
    final phones = [
      if (p.phoneNumber != null) p.phoneNumber!,
      ...p.secondaryPhones,
    ].join(', ');
    final locationParts = [
      if (p.address != null) p.address!,
      if (p.village != null) p.village!,
      if (p.city != null) p.city!,
      if (p.state != null) p.state!,
    ].join(', ');

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: semantic.cardBorder)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: AppSpacing.md),
                  decoration: BoxDecoration(color: semantic.cardBorder, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: semantic.milaContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.person_add_alt_1_rounded, color: semantic.mila, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.qrRelativePreview,
                          style: TextStyle(color: semantic.mila, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          p.fullName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: semantic.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.isDuplicate) ...[
                const SizedBox(height: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: semantic.warningContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: semantic.warning.withValues(alpha: 0.35)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline_rounded, color: semantic.warning, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.duplicatePersonWarning,
                          style: TextStyle(color: semantic.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: semantic.cardBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: semantic.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (phones.isNotEmpty) ...[
                      _PreviewInfoRow(icon: Icons.phone_outlined, label: phones, semantic: semantic),
                      const SizedBox(height: 8),
                    ],
                    if (p.emails.isNotEmpty) ...[
                      _PreviewInfoRow(icon: Icons.email_outlined, label: p.emails.join(', '), semantic: semantic),
                      const SizedBox(height: 8),
                    ],
                    if (locationParts.isNotEmpty) ...[
                      _PreviewInfoRow(icon: Icons.location_on_outlined, label: locationParts, semantic: semantic),
                      const SizedBox(height: 8),
                    ],
                    if (p.occupation != null)
                      _PreviewInfoRow(icon: Icons.work_outline_rounded, label: p.occupation!, semantic: semantic),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _relationController,
                decoration: InputDecoration(
                  labelText: l10n.relationship,
                  prefixIcon: const Icon(Icons.diversity_3_outlined),
                  filled: true,
                  fillColor: semantic.cardBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: semantic.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(null),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: semantic.cardBorder),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    flex: 2,
                    child: ExpressButton(
                      label: l10n.addRelativeFromQr,
                      icon: Icons.person_add_alt_1_rounded,
                      isLoading: _isSaving,
                      onPressed: _saveRelative,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannedFamilyPreviewSheet extends ConsumerStatefulWidget {
  final FamilyProfileQrPayload payload;

  const _ScannedFamilyPreviewSheet({required this.payload});

  @override
  ConsumerState<_ScannedFamilyPreviewSheet> createState() => _ScannedFamilyPreviewSheetState();
}

class _ScannedFamilyPreviewSheetState extends ConsumerState<_ScannedFamilyPreviewSheet> {
  bool _includeMembers = true;
  bool _isSaving = false;

  Future<void> _saveImportedFamily() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);

    try {
      final famRepo = ref.read(familiesRepositoryProvider);
      final peopleRepo = ref.read(peopleRepositoryProvider);
      final existingFamilies = await famRepo.getAllActiveFamilies();
      final matchFamily = existingFamilies
          .where((f) => f.name.trim().toLowerCase() == widget.payload.familyName.trim().toLowerCase())
          .firstOrNull;

      final Family targetFamily;
      if (matchFamily != null) {
        targetFamily = matchFamily;
      } else {
        targetFamily = widget.payload.toNewFamily();
        await famRepo.createFamily(targetFamily);
      }

      if (_includeMembers) {
        final existingPeople = await peopleRepo.getAllActivePeople();
        final candidates = widget.payload.toRelativePersons(familyId: targetFamily.id);
        for (final candidate in candidates) {
          final dup = peopleRepo.detectDuplicate(
            ContactDraft(
              id: 'qr_fam_${candidate.id}',
              name: candidate.fullName,
              phones: candidate.allPhoneNumbers,
              emails: candidate.emails,
            ),
            existingPeople,
          );
          if (!dup.isDuplicate) {
            await peopleRepo.createPerson(candidate);
            existingPeople.add(candidate);
          }
        }
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${context.l10n.errorGeneric}: $err')),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final p = widget.payload;

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: semantic.cardBorder)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(color: semantic.cardBorder, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: semantic.infoContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.family_restroom_rounded, color: semantic.info, size: 22),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.qrFamilyPreview,
                        style: TextStyle(color: semantic.info, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        p.familyName,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: semantic.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (p.headOfFamily != null) ...[
                    _PreviewInfoRow(icon: Icons.person_outline, label: '${l10n.mukhiyaBadge}: ${p.headOfFamily}', semantic: semantic),
                    const SizedBox(height: 8),
                  ],
                  if (p.gotra != null) ...[
                    _PreviewInfoRow(icon: Icons.account_tree_outlined, label: '${l10n.gotra}: ${p.gotra}', semantic: semantic),
                    const SizedBox(height: 8),
                  ],
                  if (p.nativePlace != null || p.currentCity != null) ...[
                    _PreviewInfoRow(
                      icon: Icons.location_on_outlined,
                      label: [if (p.nativePlace != null) p.nativePlace!, if (p.currentCity != null) p.currentCity!].join(' • '),
                      semantic: semantic,
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (p.primaryPhone != null)
                    _PreviewInfoRow(icon: Icons.phone_outlined, label: p.primaryPhone!, semantic: semantic),
                  if (p.members.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: p.members
                          .map(
                            (m) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: semantic.cardSubtleBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: semantic.cardBorder),
                              ),
                              child: Text(
                                m.relationship.isNotEmpty ? '${m.name} (${m.relationship})' : m.name,
                                style: TextStyle(color: semantic.textPrimary, fontSize: 11.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _includeMembers,
              activeColor: semantic.primary,
              onChanged: (val) => setState(() => _includeMembers = val),
              title: Text(
                l10n.includeMembersToggle,
                style: TextStyle(color: semantic.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: semantic.cardBorder),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  flex: 2,
                  child: ExpressButton(
                    label: l10n.addFamilyFromQr,
                    icon: Icons.group_add_rounded,
                    isLoading: _isSaving,
                    onPressed: _saveImportedFamily,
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
