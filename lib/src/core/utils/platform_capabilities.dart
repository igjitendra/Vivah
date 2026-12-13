import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Centralized runtime platform capability detection across Mobile and Desktop.
/// Prevents mobile-only plugins (e.g., Windows/Linux camera QR scanner) from
/// being instantiated on unsupported desktop targets.
class PlatformCapabilities {
  PlatformCapabilities._();

  static bool get isDesktop =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  static bool get isWindowsOrLinux =>
      !kIsWeb && (Platform.isWindows || Platform.isLinux);

  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static bool get isMobile =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// `mobile_scanner` supports Android, iOS, and macOS natively; Windows and
  /// Linux desktop use clipboard/file QR import instead.
  static bool get supportsCameraQrScanner =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);

  /// Live photo capture is only available on mobile devices; desktop uses
  /// native file selection.
  static bool get supportsCameraPhoto =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Windows and Linux prefer native "Save As" / clipboard flows over mobile
  /// share sheets.
  static bool get supportsNativeShareSheet =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS || Platform.isMacOS);
}

/// Bridges Flutter desktop shortcuts (`F11`) to native Windows/Linux/macOS
/// fullscreen window method channels (`vyavahaar/window`).
class DesktopWindowService {
  DesktopWindowService._();

  static const MethodChannel _channel = MethodChannel('vyavahaar/window');
  static bool _isFullscreen = false;

  static bool get isFullscreen => _isFullscreen;

  static Future<void> toggleFullscreen() async {
    if (!PlatformCapabilities.isDesktop) return;
    final next = !_isFullscreen;
    _isFullscreen = next;
    try {
      await _channel.invokeMethod<void>('fullscreen', next);
    } catch (_) {
      // Safe no-op in widget tests or runners without window channel.
    }
  }
}
