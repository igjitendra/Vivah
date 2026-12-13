import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_providers.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/localization/locale_notifier.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/theme/express_type.dart';
import '../../../core/theme/theme_notifier.dart';
import '../../../core/theme/ui_preferences_notifier.dart';
import '../../../shared/widgets/app_logo.dart';
import '../../../shared/widgets/express_settings_kit.dart';
import '../../../shared/widgets/express_shapes.dart';
import '../../../shared/widgets/express_squish.dart';
import '../../budget/presentation/budget_providers.dart';
import '../../security/data/app_lock_notifier.dart';
import '../../settings/presentation/settings_subpages.dart';
import '../../settings/services/backup_service.dart';
import 'legal_content.dart';

Future<void> _launchExternalLink(
  BuildContext context,
  Uri uri,
  AppLocalizations l10n,
) async {
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.tr(
              'Could not open link cleanly. Copied address instead.',
              'लिंक नहीं खुल सका। पता कॉपी कर लें: ${uri.toString()}',
              'لنک نہیں کھل سکا۔',
            ),
          ),
        ),
      );
      await Clipboard.setData(ClipboardData(text: uri.toString()));
    }
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: uri.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.tr(
              'Copied to clipboard: ${uri.toString()}',
              'क्लिपबोर्ड पर कॉपी हुआ: ${uri.toString()}',
              'کلپ بورڈ پر کاپی ہو گیا',
            ),
          ),
        ),
      );
    }
  }
}

void showVyavahaarLicensesPage(BuildContext context, AppLocalizations l10n) {
  showLicensePage(
    context: context,
    applicationName: l10n.appName,
    applicationVersion: kVyavahaarAppVersion,
    applicationIcon: const Padding(
      padding: EdgeInsets.only(bottom: 8),
      child: AppSymbol(size: 40, useAssetFallback: false),
    ),
    applicationLegalese:
        '© ${DateTime.now().year} ${LegalPublisherInfo.companyName} (${LegalPublisherInfo.developerName})\n'
        '${LegalPublisherInfo.packageId} • MIT Open Source',
  );
}

/// Unified Legal & Compliance Hub (`/legal`) — Privacy Policy, Terms, Disclaimer,
/// Permissions & Data Safety audit, Open-Source Licenses, and Help Center shortcut.
class LegalHubScreen extends ConsumerWidget {
  const LegalHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final isExpress = uiPrefs.isExpressStyle;

    return SettingsSubPageScaffold(
      title: l10n.legalPoliciesTitle,
      isExpressStyle: isExpress,
      isCompact: uiPrefs.compactMode,
      children: [
        _PublisherComplianceCard(
          semantic: semantic,
          l10n: l10n,
          isExpress: isExpress,
        ),
        const SizedBox(height: 14),
        ExpressSectionLabel(l10n.legalPoliciesTitle),
        SettingsAdaptiveGroup(
          isExpress: isExpress,
          children: [
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.privacy_tip_outlined,
              tint: semantic.mila,
              title: l10n.privacyPolicyTitle,
              subtitle: l10n.tr(
                '100% offline SQLite, AES-256-GCM & Data Safety',
                '100% ऑफ़लाइन सुरक्षा, एन्क्रिप्शन व डेटा नीति',
                '100% آف لائن رازداری اور ڈیٹا تحفظ',
              ),
              onTap: () => _openDoc(context, LegalDocKind.privacy),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.gavel_rounded,
              tint: semantic.primary,
              title: l10n.termsConditionsTitle,
              subtitle: l10n.tr(
                'License, data ownership & backup rules',
                'उपयोग की शर्तें व बैकअप नियम',
                'استعمال کی شرائط اور لائسنس',
              ),
              onTap: () => _openDoc(context, LegalDocKind.terms),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.verified_user_outlined,
              tint: semantic.warning,
              title: l10n.disclaimerTitle,
              subtitle: l10n.tr(
                'Personal family diary notice (not a bank)',
                'केवल पारिवारिक डायरी सूचना (बैंक/UPI नहीं)',
                'صرف ذاتی ڈائری نوٹس',
              ),
              onTap: () => _openDoc(context, LegalDocKind.disclaimer),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.security_rounded,
              tint: semantic.info,
              title: l10n.permissionsSafetyTitle,
              subtitle: l10n.tr(
                'Exact Play Store permissions audit',
                'Play Store अनुमतियाँ व डेटा सुरक्षा रिपोर्ट',
                'ایپ اجازتوں اور تحفظ کی تفصیل',
              ),
              onTap: () => _openDoc(context, LegalDocKind.permissions),
            ),
          ],
        ),
        ExpressSectionLabel(
          l10n.tr('Licenses & Support', 'लाइसेंस व सहायता', 'لائسنس اور مدد'),
        ),
        SettingsAdaptiveGroup(
          isExpress: isExpress,
          children: [
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.description_outlined,
              tint: semantic.secondary,
              title: l10n.openSourceLicensesTitle,
              subtitle: l10n.tr(
                'Flutter, Drift SQLite, Cryptography & PDF packages',
                'प्रयुक्त ओपन-सोर्स पैकेज लाइसेंस देखें',
                'اوپن سورس لائسنس دیکھیں',
              ),
              onTap: () => showVyavahaarLicensesPage(context, l10n),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.support_agent_rounded,
              tint: semantic.primary,
              title: l10n.helpSupportTitle,
              subtitle: l10n.helpSupportSubtitle,
              onTap: () => _openSupport(context),
            ),
          ],
        ),
      ],
    );
  }

  void _openDoc(BuildContext context, LegalDocKind kind) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/legal/${kind.routeSlug}');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => LegalDocumentScreen(kind: kind)),
      );
    }
  }

  void _openSupport(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/support');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const HelpSupportScreen()),
      );
    }
  }
}

/// Full offline reader for any legal/policy document (`/legal/:doc`).
class LegalDocumentScreen extends ConsumerWidget {
  final LegalDocKind kind;

  const LegalDocumentScreen({super.key, required this.kind});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final isExpress = uiPrefs.isExpressStyle;
    final doc = LegalDocumentContent.build(kind, l10n);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          doc.title,
          style: TextStyle(
            color: semantic.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip: l10n.onlineHelpLabel,
            icon: Icon(Icons.open_in_new_rounded, color: semantic.primary),
            onPressed: () =>
                _launchExternalLink(context, Uri.parse(doc.webUrl), l10n),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: semantic.milaContainer,
                  borderRadius: BorderRadius.circular(isExpress ? 22 : 16),
                  border: Border.all(color: semantic.milaBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: semantic.milaBadgeBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        doc.badge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: semantic.mila,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      doc.summary,
                      style: TextStyle(
                        color: semantic.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${LegalPublisherInfo.companyName} • ${LegalPublisherInfo.developerName} • ${LegalPublisherInfo.effectiveDate}',
                      style: TextStyle(
                        color: semantic.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (doc.permissionRows.isNotEmpty) ...[
                ExpressSectionLabel(l10n.permissionsSafetyTitle),
                ...doc.permissionRows.map(
                  (row) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: semantic.cardBg,
                      borderRadius: BorderRadius.circular(isExpress ? 18 : 14),
                      border: Border.all(color: semantic.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              row.permission,
                              style: TextStyle(
                                color: semantic.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: semantic.milaContainer,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                row.cloudSharing,
                                style: TextStyle(
                                  color: semantic.mila,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          row.purpose,
                          style: TextStyle(
                            color: semantic.textPrimary,
                            fontSize: 13,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              ...doc.sections.map(
                (sec) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: semantic.cardBg,
                    borderRadius: BorderRadius.circular(isExpress ? 20 : 16),
                    border: Border.all(color: semantic.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec.title,
                        style: TextStyle(
                          color: semantic.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sec.body,
                        style: TextStyle(
                          color: semantic.textSecondary,
                          fontSize: 13.5,
                          height: 1.48,
                        ),
                      ),
                      if (sec.bullets.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ...sec.bullets.map(
                          (b) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 16,
                                  color: semantic.mila,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    b,
                                    style: TextStyle(
                                      color: semantic.textPrimary,
                                      fontSize: 13,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    _launchExternalLink(context, Uri.parse(doc.webUrl), l10n),
                icon: const Icon(Icons.language_rounded, size: 18),
                label: Text('${l10n.onlineHelpLabel} (vyavahaar.procsctools.in)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Complete Help, Support, FAQ & Data Deletion Center (`/support`).
class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  bool _isErasing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = AppSemanticColors.of(context);
    final uiPrefs = ref.watch(uiPreferencesProvider);
    final isExpress = uiPrefs.isExpressStyle;
    final faqs = LegalDocumentContent.buildFaqs(l10n);

    return SettingsSubPageScaffold(
      title: l10n.helpSupportTitle,
      isExpressStyle: isExpress,
      isCompact: uiPrefs.compactMode,
      children: [
        _PublisherComplianceCard(
          semantic: semantic,
          l10n: l10n,
          isExpress: isExpress,
        ),
        ExpressSectionLabel(
          l10n.tr('Direct Developer Contact', 'सीधा डेवलपर संपर्क', 'براہِ راست رابطہ'),
        ),
        SettingsAdaptiveGroup(
          isExpress: isExpress,
          children: [
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.email_outlined,
              tint: semantic.primary,
              title: l10n.emailSupportLabel,
              subtitle: LegalPublisherInfo.supportEmail,
              onTap: () => _sendSupportEmail(context, l10n),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.call_outlined,
              tint: semantic.mila,
              title: l10n.callSupportLabel,
              subtitle: LegalPublisherInfo.supportPhoneDisplay,
              onTap: () => _launchExternalLink(
                context,
                Uri.parse('tel:${LegalPublisherInfo.supportPhoneTel}'),
                l10n,
              ),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.menu_book_outlined,
              tint: semantic.info,
              title: l10n.onlineHelpLabel,
              subtitle: 'vyavahaar.procsctools.in/tutorials.html',
              onTap: () => _launchExternalLink(
                context,
                Uri.parse(LegalPublisherInfo.tutorialsUrl),
                l10n,
              ),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.bug_report_outlined,
              tint: semantic.warning,
              title: l10n.tr('Bug Report / GitHub Issues', 'बग रिपोर्ट / सुझाव', 'بگ رپورٹ / تجویز'),
              subtitle: 'github.com/igjitendra/Vivah/issues',
              onTap: () => _launchExternalLink(
                context,
                Uri.parse(LegalPublisherInfo.githubIssuesUrl),
                l10n,
              ),
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.copy_all_rounded,
              tint: semantic.secondary,
              title: l10n.tr('Copy App Diagnostics', 'डायग्नोस्टिक विवरण कॉपी करें', 'تشخیصی معلومات کاپی کریں'),
              subtitle: '$kVyavahaarAppVersion • ${Platform.operatingSystem}',
              onTap: () => _copyDiagnostics(context, l10n),
            ),
          ],
        ),
        ExpressSectionLabel(l10n.faqTitle),
        ...faqs.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Material(
              color: semantic.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(isExpress ? 18 : 14),
                side: BorderSide(color: semantic.cardBorder),
              ),
              clipBehavior: Clip.antiAlias,
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  iconColor: semantic.primary,
                  collapsedIconColor: semantic.textSecondary,
                  title: Text(
                    item.question,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        item.answer,
                        style: TextStyle(
                          color: semantic.textSecondary,
                          fontSize: 13,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        ExpressSectionLabel(
          l10n.tr('Privacy & Data Deletion', 'डेटा नियंत्रण व सफ़ाई', 'ڈیٹا کنٹرول اور حذف'),
        ),
        SettingsAdaptiveGroup(
          isExpress: isExpress,
          children: [
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.policy_outlined,
              tint: semantic.info,
              title: l10n.legalPoliciesTitle,
              subtitle: l10n.legalPoliciesSubtitle,
              onTap: () {
                final router = GoRouter.maybeOf(context);
                if (router != null) {
                  router.push('/legal');
                } else {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const LegalHubScreen()),
                  );
                }
              },
            ),
            SettingsAdaptiveRow(
              isExpress: isExpress,
              icon: Icons.delete_forever_outlined,
              tint: semantic.diya,
              title: l10n.eraseAllDataTitle,
              subtitle: _isErasing
                  ? l10n.tr('Erasing...', 'मिटाया जा रहा है...', 'حذف ہو رہا ہے...')
                  : l10n.eraseAllDataSubtitle,
              onTap: _isErasing ? null : () => _confirmEraseAllData(l10n),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _sendSupportEmail(BuildContext context, AppLocalizations l10n) async {
    final diag = await _buildDiagnosticText();
    final uri = Uri(
      scheme: 'mailto',
      path: LegalPublisherInfo.supportEmail,
      queryParameters: {
        'subject': 'Vyavahaar $kVyavahaarAppVersion Support / Feedback',
        'body': '\n\n---\n$diag',
      },
    );
    if (context.mounted) {
      await _launchExternalLink(context, uri, l10n);
    }
  }

  Future<void> _copyDiagnostics(BuildContext context, AppLocalizations l10n) async {
    final diag = await _buildDiagnosticText();
    await Clipboard.setData(ClipboardData(text: diag));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n.tr(
              'Support details copied (no personal ledger data included).',
              'ऐप विवरण कॉपी हुआ (कोई व्यक्तिगत बही डेटा नहीं)।',
              'ایپ کی تفصیلات کاپی ہو گئیں۔',
            ),
          ),
        ),
      );
    }
  }

  Future<String> _buildDiagnosticText() async {
    final db = ref.read(databaseProvider);
    final stats = await BackupService(db).getStorageOverview();
    return 'App: Vyavahaar $kVyavahaarAppVersion (${LegalPublisherInfo.packageId})\n'
        'Platform: ${Platform.operatingSystem}\n'
        'Records: ${stats.entriesCount} entries, ${stats.eventsCount} events, ${stats.peopleCount} people';
  }

  Future<void> _confirmEraseAllData(AppLocalizations l10n) async {
    final semantic = AppSemanticColors.of(context);
    final controller = TextEditingController();
    var canConfirm = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: semantic.cardBg,
          title: Text(
            l10n.eraseAllDataTitle,
            style: TextStyle(color: semantic.diya, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.tr(
                  'This permanently deletes all ledger entries, events, relatives, budgets, reminders, and attached bill photos stored on this device. This cannot be undone unless you saved an Encrypted Backup first.\n\nType DELETE below to confirm:',
                  'यह आपके फ़ोन से सभी बही एंट्री, कार्यक्रम, रिश्तेदार, बजट, रिमाइंडर और बिल फ़ोटो स्थायी रूप से मिटा देगा। बैकअप के बिना इसे वापस नहीं लाया जा सकता।\n\nपुष्टि करने के लिए DELETE लिखें:',
                  'اس سے اس ڈیوائس پر موجود تمام کھاتے، تقریبات، رشتہ دار، بجٹ اور تصاویر مستقل طور پر حذف ہو جائیں گی۔ تصدیق کے لیے نیچے DELETE لکھیں:',
                ),
                style: TextStyle(color: semantic.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'DELETE',
                  isDense: true,
                ),
                onChanged: (val) {
                  setDialogState(() {
                    canConfirm = val.trim().toUpperCase() == 'DELETE';
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: semantic.diya),
              onPressed: canConfirm ? () => Navigator.of(ctx).pop(true) : null,
              child: Text(
                l10n.tr('Erase Everything', 'सब मिटाएँ', 'سب حذف کریں'),
              ),
            ),
          ],
        ),
      ),
    );
    controller.dispose();

    if (confirmed != true || !mounted) return;
    setState(() => _isErasing = true);
    try {
      final db = ref.read(databaseProvider);
      await BackupService(db).eraseAllLocalData();
      await ref.read(appLockProvider.notifier).disableLock();

      ref.invalidate(dashboardSummaryProvider);
      ref.invalidate(entriesListProvider);
      ref.invalidate(activePeopleListProvider);
      ref.invalidate(archivedPeopleListProvider);
      ref.invalidate(activeEventsListProvider);
      ref.invalidate(archivedEventsListProvider);
      ref.invalidate(activeFamiliesListProvider);
      ref.invalidate(familyProfileProvider);
      ref.invalidate(customEventTypesProvider);
      ref.invalidate(entryProofProvider);
      ref.invalidate(eventDetailProvider);
      ref.invalidate(personHistoryStatsProvider);
      ref.invalidate(budgetDashboardProvider);
      ref.invalidate(themeProvider);
      ref.invalidate(uiPreferencesProvider);
      ref.invalidate(localeProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.tr(
                'All local app data erased cleanly.',
                'सभी स्थानीय डेटा सफलतापूर्वक साफ़ कर दिया गया।',
                'تمام مقامی ڈیٹا کامیابی سے صاف کر دیا گیا۔',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isErasing = false);
    }
  }
}

class _PublisherComplianceCard extends StatelessWidget {
  final AppSemanticColors semantic;
  final AppLocalizations l10n;
  final bool isExpress;

  const _PublisherComplianceCard({
    required this.semantic,
    required this.l10n,
    required this.isExpress,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(isExpress ? 22 : 16),
        border: Border.all(color: semantic.cardBorder),
      ),
      child: Row(
        children: [
          ExpressBlob(
            size: 46,
            color: semantic.primary.withValues(alpha: 0.14),
            shape: ExpressShape.cookie,
            child: Icon(
              Icons.verified_outlined,
              color: semantic.primary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.appName} • ${LegalPublisherInfo.companyName}',
                  style: ExpressType.titleMedium(
                    color: semantic.textPrimary,
                    weight: FontWeight.w800,
                  ).copyWith(fontSize: 15),
                ),
                const SizedBox(height: 2),
                Text(
                  '${LegalPublisherInfo.developerName} • $kVyavahaarAppVersion • ${LegalPublisherInfo.packageId}',
                  style: TextStyle(
                    color: semantic.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
