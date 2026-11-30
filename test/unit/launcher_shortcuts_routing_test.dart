import 'package:flutter_test/flutter_test.dart';
import 'package:vyavahaar/src/core/services/native_platform_service.dart';

void main() {
  group('NativePlatformService.parseRoutePayload', () {
    test('returns null for null or empty payloads', () {
      expect(NativePlatformService.parseRoutePayload(null), isNull);
      expect(NativePlatformService.parseRoutePayload(''), isNull);
      expect(NativePlatformService.parseRoutePayload('__quick__:'), isNull);
    });

    test('parses quick isolated shortcut and widget routes cleanly', () {
      final mila = NativePlatformService.parseRoutePayload(
        '__quick__:/entry/new?direction=received',
      );
      expect(mila, isNotNull);
      expect(mila!.route, '/entry/new?direction=received');
      expect(mila.isQuickIsolated, isTrue);

      final qr = NativePlatformService.parseRoutePayload(
        '__quick__:/scan-event',
      );
      expect(qr, isNotNull);
      expect(qr!.route, '/scan-event');
      expect(qr.isQuickIsolated, isTrue);
    });

    test('parses normal notification routes as non-isolated', () {
      final target = NativePlatformService.parseRoutePayload('/reminders');
      expect(target, isNotNull);
      expect(target!.route, '/reminders');
      expect(target.isQuickIsolated, isFalse);
    });
  });
}
