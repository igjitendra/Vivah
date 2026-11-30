import 'dart:convert';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../app/app_providers.dart';
import '../../../core/services/native_platform_service.dart';

class AppLockState {
  final bool isInitialized;
  final bool isEnabled;
  final bool biometricEnabled;
  final bool isLocked;
  final bool biometricSupported;

  const AppLockState({
    this.isInitialized = false,
    this.isEnabled = false,
    this.biometricEnabled = false,
    this.isLocked = false,
    this.biometricSupported = false,
  });

  AppLockState copyWith({
    bool? isInitialized,
    bool? isEnabled,
    bool? biometricEnabled,
    bool? isLocked,
    bool? biometricSupported,
  }) {
    return AppLockState(
      isInitialized: isInitialized ?? this.isInitialized,
      isEnabled: isEnabled ?? this.isEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      isLocked: isLocked ?? this.isLocked,
      biometricSupported: biometricSupported ?? this.biometricSupported,
    );
  }
}

class AppLockNotifier extends StateNotifier<AppLockState> {
  final Ref _ref;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const _keyEnabled = 'app_lock_enabled';
  static const _keyBiometric = 'app_lock_biometric';
  static const _keyPinHash = 'app_lock_pin_hash';
  static const _keyPinSalt = 'app_lock_pin_salt';

  AppLockNotifier(this._ref) : super(const AppLockState()) {
    _init();
  }

  Future<void> _init() async {
    bool enabled = false;
    bool bioEnabled = false;
    bool hasPin = false;
    try {
      final repo = _ref.read(settingsRepositoryProvider);
      enabled = (await repo.getSetting(_keyEnabled)) == 'true';
      bioEnabled = (await repo.getSetting(_keyBiometric)) == 'true';
    } catch (_) {}

    try {
      final hash = await _storage.read(key: _keyPinHash);
      hasPin = hash != null && hash.isNotEmpty;
    } catch (_) {}

    final bioSupported = await NativePlatformService.canUseBiometrics();
    final effectiveEnabled = enabled && hasPin;

    state = state.copyWith(
      isInitialized: true,
      isEnabled: effectiveEnabled,
      biometricEnabled: bioEnabled && bioSupported,
      isLocked: effectiveEnabled,
      biometricSupported: bioSupported,
    );
  }

  Future<String> _hashPin(String pin, String salt) async {
    final algo = Sha256();
    final digest = await algo.hash(utf8.encode('$salt:$pin'));
    return base64Encode(digest.bytes);
  }

  String _generateSalt() {
    final rnd = Random.secure();
    final bytes = List<int>.generate(16, (_) => rnd.nextInt(256));
    return base64Encode(bytes);
  }

  Future<void> enableWithPin(String pin, {bool enableBiometric = false}) async {
    final salt = _generateSalt();
    final hash = await _hashPin(pin, salt);
    await _storage.write(key: _keyPinSalt, value: salt);
    await _storage.write(key: _keyPinHash, value: hash);

    final repo = _ref.read(settingsRepositoryProvider);
    await repo.setSetting(_keyEnabled, 'true');
    await repo.setSetting(
        _keyBiometric, (enableBiometric && state.biometricSupported).toString());

    state = state.copyWith(
      isEnabled: true,
      biometricEnabled: enableBiometric && state.biometricSupported,
      isLocked: false,
    );
  }

  Future<void> setBiometricEnabled(bool value) async {
    final repo = _ref.read(settingsRepositoryProvider);
    await repo.setSetting(_keyBiometric, value.toString());
    state = state.copyWith(
      biometricEnabled: value && state.biometricSupported,
    );
  }

  Future<void> disableLock() async {
    await _storage.delete(key: _keyPinSalt);
    await _storage.delete(key: _keyPinHash);
    final repo = _ref.read(settingsRepositoryProvider);
    await repo.setSetting(_keyEnabled, 'false');
    await repo.setSetting(_keyBiometric, 'false');

    state = state.copyWith(
      isEnabled: false,
      biometricEnabled: false,
      isLocked: false,
    );
  }

  Future<bool> verifyPin(String pin) async {
    final salt = await _storage.read(key: _keyPinSalt);
    final storedHash = await _storage.read(key: _keyPinHash);
    if (salt == null || storedHash == null) return false;
    final computed = await _hashPin(pin, salt);
    if (computed == storedHash) {
      state = state.copyWith(isLocked: false);
      return true;
    }
    return false;
  }

  Future<bool> unlockWithBiometric({
    required String title,
    required String cancelLabel,
  }) async {
    final ok = await NativePlatformService.authenticateBiometric(
      title: title,
      cancelLabel: cancelLabel,
    );
    if (ok) {
      state = state.copyWith(isLocked: false);
    }
    return ok;
  }

  void lockIfEnabled() {
    if (state.isEnabled && !state.isLocked) {
      state = state.copyWith(isLocked: true);
    }
  }
}

final appLockProvider = StateNotifierProvider<AppLockNotifier, AppLockState>((ref) {
  return AppLockNotifier(ref);
});
