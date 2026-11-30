import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../shared/widgets/app_logo.dart';
import '../data/app_lock_notifier.dart';

/// Full-screen 4-digit PIN & Biometric unlock overlay.
class AppLockScreen extends ConsumerStatefulWidget {
  const AppLockScreen({super.key});

  @override
  ConsumerState<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends ConsumerState<AppLockScreen> {
  String _entered = '';
  bool _hasError = false;
  bool _checking = false;
  bool _autoBiometricTried = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tryBiometricIfConfigured();
    });
  }

  Future<void> _tryBiometricIfConfigured() async {
    if (_autoBiometricTried || !mounted) return;
    _autoBiometricTried = true;
    final lockState = ref.read(appLockProvider);
    if (lockState.biometricEnabled) {
      final l10n = context.l10n;
      await ref.read(appLockProvider.notifier).unlockWithBiometric(
            title: l10n.appLockTitle,
            cancelLabel: l10n.cancel,
          );
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_checking || _entered.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _hasError = false;
      _entered += digit;
    });

    if (_entered.length == 4) {
      setState(() => _checking = true);
      final ok = await ref.read(appLockProvider.notifier).verifyPin(_entered);
      if (!mounted) return;
      if (!ok) {
        HapticFeedback.heavyImpact();
        setState(() {
          _entered = '';
          _hasError = true;
          _checking = false;
        });
      } else {
        setState(() => _checking = false);
      }
    }
  }

  void _onBackspace() {
    if (_checking || _entered.isEmpty) return;
    setState(() {
      _hasError = false;
      _entered = _entered.substring(0, _entered.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final lockState = ref.watch(appLockProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: semantic.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: AppSymbol(
                size: 40,
                pageColor: semantic.heroHighlight,
                checkmarkColor: semantic.primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.appLockTitle,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: semantic.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _hasError ? l10n.appLockWrongPin : l10n.appLockEnterPin,
              style: TextStyle(
                fontSize: 13,
                fontWeight: _hasError ? FontWeight.w700 : FontWeight.w500,
                color: _hasError ? semantic.diya : semantic.textSecondary,
              ),
            ),
            const SizedBox(height: 24),

            // 4 PIN Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _entered.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _hasError
                        ? semantic.diya
                        : (filled ? semantic.primary : Colors.transparent),
                    border: Border.all(
                      color: _hasError
                          ? semantic.diya
                          : (filled ? semantic.primary : semantic.cardBorder),
                      width: 2,
                    ),
                  ),
                );
              }),
            ),
            const Spacer(flex: 2),

            // Clean Keypad
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                children: [
                  for (final row in const [
                    ['1', '2', '3'],
                    ['4', '5', '6'],
                    ['7', '8', '9'],
                  ]) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: row
                          .map((d) => _PinKey(
                                label: d,
                                semantic: semantic,
                                onTap: () => _onDigit(d),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (lockState.biometricEnabled)
                        _IconKey(
                          icon: Icons.fingerprint_rounded,
                          semantic: semantic,
                          tint: semantic.primary,
                          onTap: () => ref
                              .read(appLockProvider.notifier)
                              .unlockWithBiometric(
                                title: l10n.appLockTitle,
                                cancelLabel: l10n.cancel,
                              ),
                        )
                      else
                        const SizedBox(width: 68, height: 68),
                      _PinKey(
                        label: '0',
                        semantic: semantic,
                        onTap: () => _onDigit('0'),
                      ),
                      _IconKey(
                        icon: Icons.backspace_outlined,
                        semantic: semantic,
                        onTap: _onBackspace,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _PinKey extends StatelessWidget {
  final String label;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _PinKey({
    required this.label,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(34),
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: semantic.cardBg,
          border: Border.all(color: semantic.cardBorder),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w700,
            color: semantic.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _IconKey extends StatelessWidget {
  final IconData icon;
  final AppSemanticColors semantic;
  final Color? tint;
  final VoidCallback onTap;

  const _IconKey({
    required this.icon,
    required this.semantic,
    this.tint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(34),
      child: SizedBox(
        width: 68,
        height: 68,
        child: Icon(icon, size: 26, color: tint ?? semantic.textSecondary),
      ),
    );
  }
}
