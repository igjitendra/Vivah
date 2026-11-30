import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../data/app_lock_notifier.dart';

/// Clean bottom sheet to configure 4-digit PIN + Biometric App Lock.
class AppLockSettingsSheet extends ConsumerStatefulWidget {
  const AppLockSettingsSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AppLockSettingsSheet(),
    );
  }

  @override
  ConsumerState<AppLockSettingsSheet> createState() =>
      _AppLockSettingsSheetState();
}

class _AppLockSettingsSheetState extends ConsumerState<AppLockSettingsSheet> {
  final _pinCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _enableBio = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final lock = ref.read(appLockProvider);
    _enableBio = lock.biometricEnabled || lock.biometricSupported;
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _savePin() async {
    final l10n = context.l10n;
    final p1 = _pinCtrl.text.trim();
    final p2 = _confirmCtrl.text.trim();
    if (p1.length != 4 || int.tryParse(p1) == null) {
      setState(() => _error = l10n.appLockSetPin);
      return;
    }
    if (p1 != p2) {
      setState(() => _error = l10n.appLockPinMismatch);
      return;
    }

    await ref.read(appLockProvider.notifier).enableWithPin(
          p1,
          enableBiometric: _enableBio,
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final lockState = ref.watch(appLockProvider);

    return Container(
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 12,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: semantic.textSecondary.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.lock_outline_rounded, color: semantic.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.appLockTitle,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: semantic.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              TextField(
                controller: _pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                style: TextStyle(color: semantic.textPrimary, letterSpacing: 6),
                decoration: InputDecoration(
                  labelText: lockState.isEnabled ? l10n.appLockChangePin : l10n.appLockSetPin,
                  counterText: '',
                  filled: true,
                  fillColor: semantic.cardSubtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: semantic.cardBorder),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _confirmCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                style: TextStyle(color: semantic.textPrimary, letterSpacing: 6),
                decoration: InputDecoration(
                  labelText: l10n.appLockConfirmPin,
                  counterText: '',
                  filled: true,
                  fillColor: semantic.cardSubtleBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: semantic.cardBorder),
                  ),
                ),
              ),

              if (lockState.biometricSupported) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.appLockBiometricToggle,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: semantic.textPrimary,
                        ),
                      ),
                    ),
                    Switch(
                      value: _enableBio,
                      activeColor: semantic.primary,
                      onChanged: (v) async {
                        setState(() => _enableBio = v);
                        if (lockState.isEnabled) {
                          await ref
                              .read(appLockProvider.notifier)
                              .setBiometricEnabled(v);
                        }
                      },
                    ),
                  ],
                ),
              ],

              if (_error != null) ...[
                const SizedBox(height: 6),
                Text(
                  _error!,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: semantic.diya,
                  ),
                ),
              ],

              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _savePin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: semantic.primary,
                  foregroundColor: semantic.onVibrant,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  l10n.save,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                ),
              ),

              if (lockState.isEnabled) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () async {
                    await ref.read(appLockProvider.notifier).disableLock();
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: Text(
                    l10n.appLockDisable,
                    style: TextStyle(
                      color: semantic.diya,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
