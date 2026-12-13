import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/services/app_engagement_service.dart';
import '../../core/services/native_platform_service.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/theme/express_type.dart';
import '../../core/utils/platform_capabilities.dart';

/// Launches Google Play Store native Review sheet on Android, or opens the
/// Play Store listing URL safely as fallback.
Future<void> openVyavahaarPlayStoreReview() async {
  if (PlatformCapabilities.isAndroid) {
    final launchedNative = await NativePlatformService.requestPlayInAppReview();
    if (launchedNative) return;
    final marketUri = Uri.parse(kVyavahaarPlayStoreMarketUrl);
    if (await canLaunchUrl(marketUri)) {
      await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      return;
    }
  }
  await launchUrl(
    Uri.parse(kVyavahaarPlayStoreWebUrl),
    mode: LaunchMode.externalApplication,
  );
}

/// Launches the official store / release destination for an available app update.
Future<void> launchVyavahaarUpdateDestination(RemoteUpdateInfo update) async {
  if (PlatformCapabilities.isAndroid) {
    final playStatus = await NativePlatformService.checkPlayInAppUpdate(
      immediate: update.forceUpdate,
    );
    if (playStatus == 'started' || playStatus == 'completed') return;

    final marketUri = Uri.parse(kVyavahaarPlayStoreMarketUrl);
    if (await canLaunchUrl(marketUri)) {
      await launchUrl(marketUri, mode: LaunchMode.externalApplication);
      return;
    }
    await launchUrl(
      Uri.parse(update.playStoreUrl),
      mode: LaunchMode.externalApplication,
    );
    return;
  }

  await launchUrl(
    Uri.parse(update.desktopReleaseUrl),
    mode: LaunchMode.externalApplication,
  );
}

/// Friendly Post-Work Rating & Review sheet triggered only after the user has
/// completed real work inside Vyavahaar.
class VyavahaarReviewBottomSheet extends StatelessWidget {
  final VoidCallback onRateNow;
  final VoidCallback onSendFeedback;
  final VoidCallback onLater;

  const VyavahaarReviewBottomSheet({
    super.key,
    required this.onRateNow,
    required this.onSendFeedback,
    required this.onLater,
  });

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onRateNow,
    required VoidCallback onSendFeedback,
    required VoidCallback onLater,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => VyavahaarReviewBottomSheet(
        onRateNow: () {
          Navigator.of(ctx).pop();
          onRateNow();
        },
        onSendFeedback: () {
          Navigator.of(ctx).pop();
          onSendFeedback();
        },
        onLater: () {
          Navigator.of(ctx).pop();
          onLater();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: BoxDecoration(
          color: semantic.cardBg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: semantic.cardBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: semantic.cardBorder,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: semantic.warning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: semantic.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  5,
                  (_) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.star_rounded,
                      size: 20,
                      color: semantic.warning,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.tr(
                'Enjoying Vyavahaar?',
                'क्या आपको व्यवहार ऐप पसंद आ रहा है?',
                'کیا آپ کو ویوہار ایپ پسند آ رہا ہے؟',
              ),
              textAlign: TextAlign.center,
              style: ExpressType.titleLarge(
                color: semantic.textPrimary,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.tr(
                'Thank you for recording your family Shagun & events with Vyavahaar! Your quick rating on Google Play helps more families discover this free offline app.',
                'परिवार का शगुन व बही-खाता सहेजने के लिए धन्यवाद! Google Play पर आपकी 5-स्टार रेटिंग अन्य परिवारों तक यह मुफ़्त ऐप पहुँचाने में मदद करती है।',
                'خاندانی شگون اور تقریبات ریکارڈ کرنے کا شکریہ! Google Play پر آپ کی ریٹنگ دیگر خاندانوں کو یہ مفت ایپ تلاش کرنے میں مدد دیتی ہے۔',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: semantic.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onRateNow,
                icon: const Icon(Icons.thumb_up_alt_rounded, size: 18),
                label: Text(
                  l10n.tr(
                    'Rate 5 Stars on Google Play',
                    'Google Play पर रेटिंग दें',
                    'Google Play پر ریٹنگ دیں',
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: semantic.primary,
                  foregroundColor: semantic.onVibrant,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onSendFeedback,
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                    label: Text(
                      l10n.tr('Give Feedback', 'सुझाव दें', 'تجویز دیں'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: semantic.textPrimary,
                      side: BorderSide(color: semantic.cardBorder),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextButton(
                    onPressed: onLater,
                    style: TextButton.styleFrom(
                      foregroundColor: semantic.textSecondary,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      l10n.tr('Maybe Later', 'बाद में', 'بعد میں'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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

/// Update Available popup dialog driven by `version.json` and Google Play Core.
class VyavahaarUpdateDialog extends StatelessWidget {
  final RemoteUpdateInfo update;
  final String currentVersionLabel;
  final VoidCallback onUpdateNow;
  final VoidCallback? onLater;

  const VyavahaarUpdateDialog({
    super.key,
    required this.update,
    required this.currentVersionLabel,
    required this.onUpdateNow,
    this.onLater,
  });

  static Future<void> show(
    BuildContext context, {
    required RemoteUpdateInfo update,
    required String currentVersionLabel,
    required VoidCallback onUpdateNow,
    VoidCallback? onLater,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: !update.forceUpdate && onLater != null,
      builder: (ctx) => PopScope(
        canPop: !update.forceUpdate && onLater != null,
        child: VyavahaarUpdateDialog(
          update: update,
          currentVersionLabel: currentVersionLabel,
          onUpdateNow: () {
            if (!update.forceUpdate) Navigator.of(ctx).pop();
            onUpdateNow();
          },
          onLater: onLater == null
              ? null
              : () {
                  Navigator.of(ctx).pop();
                  onLater();
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final notes = update.localizedNotes(l10n.locale.languageCode);

    return AlertDialog(
      backgroundColor: semantic.cardBg,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: semantic.cardBorder),
      ),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 4, 22, 16),
      actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: semantic.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.system_update_rounded,
              color: semantic.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.tr(
                    'New Update Available',
                    'नया अपडेट उपलब्ध है!',
                    'نیا اپ ڈیٹ دستیاب ہے!',
                  ),
                  style: ExpressType.titleMedium(
                    color: semantic.textPrimary,
                    weight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$currentVersionLabel  →  v${update.latestVersion}+${update.latestBuild}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: semantic.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notes.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: semantic.cardSubtleBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: Text(
                notes,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: semantic.textPrimary,
                ),
              ),
            )
          else
            Text(
              l10n.tr(
                'A newer version of Vyavahaar is ready with improvements and fixes.',
                'बेहतर सुविधाओं और सुधारों के साथ व्यवहार ऐप का नया संस्करण तैयार है।',
                'بہتر سہولیات اور اصلاحات کے ساتھ ویوہار کا نیا ورژن تیار ہے۔',
              ),
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: semantic.textSecondary,
              ),
            ),
        ],
      ),
      actions: [
        if (!update.forceUpdate && onLater != null)
          TextButton(
            onPressed: onLater,
            child: Text(
              l10n.tr('Later', 'बाद में', 'بعد میں'),
              style: TextStyle(color: semantic.textSecondary),
            ),
          ),
        FilledButton.icon(
          onPressed: onUpdateNow,
          icon: const Icon(Icons.download_rounded, size: 18),
          label: Text(
            l10n.tr('Update Now', 'अभी अपडेट करें', 'ابھی اپ ڈیٹ کریں'),
          ),
          style: FilledButton.styleFrom(
            backgroundColor: semantic.primary,
            foregroundColor: semantic.onVibrant,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}
