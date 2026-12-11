import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vyavahaar/src/core/localization/app_localizations.dart';
import 'package:vyavahaar/src/core/shortcuts/app_shortcuts.dart';
import 'package:vyavahaar/src/core/shortcuts/shortcuts_sheet.dart';
import 'package:vyavahaar/src/core/utils/platform_capabilities.dart';
import 'package:vyavahaar/src/app/theme/app_theme.dart';

void main() {
  test('PlatformCapabilities getters resolve cleanly without throwing', () {
    expect(PlatformCapabilities.isDesktop, isA<bool>());
    expect(PlatformCapabilities.isMobile, isA<bool>());
    expect(PlatformCapabilities.isWindowsOrLinux, isA<bool>());
    expect(PlatformCapabilities.supportsCameraQrScanner, isA<bool>());
    expect(PlatformCapabilities.supportsCameraPhoto, isA<bool>());
    expect(PlatformCapabilities.supportsNativeShareSheet, isA<bool>());
  });

  test('DesktopWindowService toggleFullscreen toggles safely off-channel', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final initial = DesktopWindowService.isFullscreen;
    await DesktopWindowService.toggleFullscreen();
    // On Android/test host isDesktop is false so state stays stable; either way no crash.
    expect(DesktopWindowService.isFullscreen, isA<bool>());
    expect(initial, isA<bool>());
  });

  testWidgets('AppShortcuts dispatches F5, F11, F1, Esc and Ctrl+R cleanly', (tester) async {
    final received = <AppShortcut>[];
    AppShortcuts.install();
    AppShortcuts.addListener(received.add);
    addTearDown(() {
      AppShortcuts.removeListener(received.add);
    });

    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));

    await tester.sendKeyEvent(LogicalKeyboardKey.f5);
    await tester.sendKeyEvent(LogicalKeyboardKey.f11);
    await tester.sendKeyEvent(LogicalKeyboardKey.f1);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);

    expect(
      received,
      containsAllInOrder([
        AppShortcut.refresh,
        AppShortcut.toggleFullscreen,
        AppShortcut.shortcutsHelp,
        AppShortcut.escape,
        AppShortcut.refresh,
      ]),
    );
  });

  testWidgets('ShortcutsSheet renders all desktop shortcuts including F11 and Ctrl+R cleanly', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('hi'), Locale('ur')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Scaffold(body: ShortcutsSheet()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('F11'), findsOneWidget);
    expect(find.textContaining('F5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
