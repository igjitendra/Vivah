import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/app_providers.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../budget/presentation/budget_providers.dart';
import '../../../people/data/people_organizer_repository.dart';
import '../../../reminders/data/live_notification_notifier.dart';
import '../../../reports/services/csv_service.dart';
import '../../../reports/services/pdf_service.dart';
import '../../../settings/services/backup_service.dart';

/// Direct Quick Export Tool Modal launched straight from the Home Dashboard
/// (saves & shares A4 Full Bahi PDF, Village-wise Bahi PDF, or CSV Excel immediately).
Future<void> showQuickExportToolSheet({
  required BuildContext context,
  required WidgetRef ref,
  VoidCallback? onOpenReportsCharts,
}) async {
  final l10n = AppLocalizations.of(context);
  final semantic = AppSemanticColors.of(context);
  var busyKey = '';

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: semantic.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> runExport(
          String key,
          Future<void> Function() task,
        ) async {
          if (busyKey.isNotEmpty) return;
          setModalState(() => busyKey = key);
          try {
            await task();
            if (ctx.mounted) Navigator.pop(ctx);
          } catch (e) {
            if (ctx.mounted) {
              setModalState(() => busyKey = '');
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(content: Text('${l10n.errorGeneric}: $e')),
              );
            }
          }
        }

        final entries = ref.read(entriesListProvider(null)).value ?? const [];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.quickExportTitle,
                        style: TextStyle(
                          color: semantic.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (onOpenReportsCharts != null)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onOpenReportsCharts();
                        },
                        icon: const Icon(Icons.insights_rounded, size: 17),
                        label: Text(l10n.reports),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _ToolActionRow(
                  icon: Icons.picture_as_pdf_rounded,
                  tint: semantic.warning,
                  title: l10n.quickFullBahiPdf,
                  subtitle: '${entries.length} ${l10n.items}',
                  isLoading: busyKey == 'full_pdf',
                  semantic: semantic,
                  onTap: () => runExport('full_pdf', () async {
                    final file = await PdfService.generateLedgerPdf(
                      entries: entries,
                      title: l10n.appName,
                      l10n: l10n,
                    );
                    await PdfService.printOrSharePdf(file);
                  }),
                ),
                const SizedBox(height: 8),
                _ToolActionRow(
                  icon: Icons.menu_book_rounded,
                  tint: semantic.primary,
                  title: l10n.villageRegisterPdf,
                  subtitle: '${entries.length} ${l10n.items}',
                  isLoading: busyKey == 'village_pdf',
                  semantic: semantic,
                  onTap: () => runExport('village_pdf', () async {
                    final file = await PdfService.generateVillageRegisterPdf(
                      entries: entries,
                      title: l10n.villageRegisterPdf,
                      l10n: l10n,
                    );
                    await PdfService.printOrSharePdf(file);
                  }),
                ),
                const SizedBox(height: 8),
                _ToolActionRow(
                  icon: Icons.table_chart_outlined,
                  tint: semantic.mila,
                  title: l10n.quickCsvExport,
                  subtitle: '.csv (Excel)',
                  isLoading: busyKey == 'csv',
                  semantic: semantic,
                  onTap: () => runExport('csv', () async {
                    final file = await CsvService.exportEntriesCsv(
                      entries,
                      l10n: l10n,
                    );
                    await CsvService.shareCsv(file);
                  }),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Direct Quick Backup & Restore Tool Modal launched straight from the Home Dashboard.
Future<void> showQuickBackupToolSheet({
  required BuildContext context,
  required WidgetRef ref,
}) async {
  final l10n = AppLocalizations.of(context);
  final semantic = AppSemanticColors.of(context);
  final db = ref.read(databaseProvider);
  final service = BackupService(db);
  var busyKey = '';

  void invalidateAll() {
    ref.invalidate(dashboardSummaryProvider);
    ref.invalidate(entriesListProvider);
    ref.invalidate(activePeopleListProvider);
    ref.invalidate(activeEventsListProvider);
    ref.invalidate(activeFamiliesListProvider);
    ref.invalidate(familyProfileProvider);
    ref.invalidate(budgetDashboardProvider);
    ref.read(peopleOrganizerProvider.notifier).load();
  }

  Future<String?> promptPassword({required bool isRestore}) async {
    final ctrl = TextEditingController();
    final res = await showDialog<String>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        backgroundColor: semantic.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isRestore ? l10n.restore : l10n.quickEncryptedBackup,
          style: TextStyle(
            color: semantic.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
            labelText:
                isRestore ? l10n.enterRestorePassword : l10n.enterBackupPassword,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dlgCtx, ctrl.text.trim()),
            child: Text(isRestore ? l10n.restore : l10n.save),
          ),
        ],
      ),
    );
    ctrl.dispose();
    return res;
  }

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    backgroundColor: semantic.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        Future<void> runAction(String key, Future<void> Function() task) async {
          if (busyKey.isNotEmpty) return;
          setModalState(() => busyKey = key);
          try {
            await task();
            if (ctx.mounted) Navigator.pop(ctx);
          } catch (e) {
            if (ctx.mounted) {
              setModalState(() => busyKey = '');
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(content: Text('${l10n.errorGeneric}: $e')),
              );
            }
          }
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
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
                const SizedBox(height: 12),
                Text(
                  l10n.quickBackupTitle,
                  style: TextStyle(
                    color: semantic.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                _ToolActionRow(
                  icon: Icons.folder_zip_outlined,
                  tint: semantic.mila,
                  title: l10n.backupShareBtn,
                  subtitle: '.zip',
                  isLoading: busyKey == 'zip',
                  semantic: semantic,
                  onTap: () => runAction('zip', () async {
                    final created = await service.createZipBackup();
                    await ref
                        .read(notificationPrefsProvider.notifier)
                        .markBackupCompleted();
                    await BackupService.shareBackup(created.file);
                  }),
                ),
                const SizedBox(height: 8),
                _ToolActionRow(
                  icon: Icons.enhanced_encryption_outlined,
                  tint: semantic.primary,
                  title: l10n.quickEncryptedBackup,
                  subtitle: 'AES-256 (.zip)',
                  isLoading: busyKey == 'enc_zip',
                  semantic: semantic,
                  onTap: () => runAction('enc_zip', () async {
                    final pwd = await promptPassword(isRestore: false);
                    if (pwd == null || pwd.isEmpty) return;
                    final created = await service.createZipBackup(password: pwd);
                    await ref
                        .read(notificationPrefsProvider.notifier)
                        .markBackupCompleted();
                    await BackupService.shareBackup(created.file);
                  }),
                ),
                const SizedBox(height: 8),
                _ToolActionRow(
                  icon: Icons.restore_page_outlined,
                  tint: semantic.info,
                  title: l10n.restore,
                  subtitle: '.zip / .json',
                  isLoading: busyKey == 'restore',
                  semantic: semantic,
                  onTap: () => runAction('restore', () async {
                    final picked = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: const ['zip', 'json'],
                    );
                    final path = picked?.files.single.path;
                    if (path == null) return;
                    final file = File(path);
                    final info = await service.inspectBackup(file);
                    String? pwd;
                    if (info.isEncrypted) {
                      pwd = await promptPassword(isRestore: true);
                      if (pwd == null || pwd.isEmpty) return;
                    }
                    final res = await service.restoreBackup(file, password: pwd);
                    invalidateAll();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${l10n.restoreSuccess} (${res.entriesRestored})',
                          ),
                        ),
                      );
                    }
                  }),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Launcher Sheet showing ALL direct working tools when tapping "View All"
/// on the Home Quick Actions header.
Future<void> showAllQuickToolsSheet({
  required BuildContext context,
  required WidgetRef ref,
  required VoidCallback onNewEntry,
  required VoidCallback onNewEvent,
  required VoidCallback onNewPerson,
  VoidCallback? onOpenReports,
  VoidCallback? onScanQr,
}) async {
  final l10n = AppLocalizations.of(context);
  final semantic = AppSemanticColors.of(context);
  final router = GoRouter.maybeOf(context);

  await showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: semantic.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) {
      final tools = <({
        IconData icon,
        String label,
        Color tint,
        VoidCallback onTap,
      })>[
        (
          icon: Icons.bolt_rounded,
          label: l10n.shagunCounterTitle,
          tint: semantic.mila,
          onTap: () {
            Navigator.pop(sheetCtx);
            router?.push('/counter');
          },
        ),
        (
          icon: Icons.manage_search_rounded,
          label: l10n.nautaLookupShort,
          tint: semantic.primary,
          onTap: () {
            Navigator.pop(sheetCtx);
            router?.push('/nauta');
          },
        ),
        (
          icon: Icons.post_add_rounded,
          label: l10n.quickActionEntry,
          tint: semantic.mila,
          onTap: () {
            Navigator.pop(sheetCtx);
            onNewEntry();
          },
        ),
        (
          icon: Icons.calendar_month_rounded,
          label: l10n.quickActionEvent,
          tint: semantic.diya,
          onTap: () {
            Navigator.pop(sheetCtx);
            onNewEvent();
          },
        ),
        (
          icon: Icons.person_add_alt_1_rounded,
          label: l10n.newPerson,
          tint: semantic.info,
          onTap: () {
            Navigator.pop(sheetCtx);
            onNewPerson();
          },
        ),
        (
          icon: Icons.account_balance_wallet_outlined,
          label: l10n.budgetPlannerTitle,
          tint: semantic.warning,
          onTap: () {
            Navigator.pop(sheetCtx);
            router?.push('/budget');
          },
        ),
        (
          icon: Icons.picture_as_pdf_rounded,
          label: l10n.quickExportTitle,
          tint: semantic.warning,
          onTap: () {
            Navigator.pop(sheetCtx);
            showQuickExportToolSheet(
              context: context,
              ref: ref,
              onOpenReportsCharts: onOpenReports,
            );
          },
        ),
        (
          icon: Icons.folder_zip_outlined,
          label: l10n.backupShort,
          tint: semantic.secondary,
          onTap: () {
            Navigator.pop(sheetCtx);
            showQuickBackupToolSheet(context: context, ref: ref);
          },
        ),
        (
          icon: Icons.devices_rounded,
          label: l10n.liveSyncTitle,
          tint: semantic.primary,
          onTap: () {
            Navigator.pop(sheetCtx);
            router?.push('/sync');
          },
        ),
        if (onScanQr != null)
          (
            icon: Icons.qr_code_scanner_rounded,
            label: l10n.scanEventQr,
            tint: semantic.info,
            onTap: () {
              Navigator.pop(sheetCtx);
              onScanQr();
            },
          ),
      ];

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: SingleChildScrollView(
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
                const SizedBox(height: 12),
                Text(
                  l10n.quickAllToolsTitle,
                  style: TextStyle(
                    color: semantic.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: tools.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.75,
                  ),
                  itemBuilder: (_, i) {
                    final t = tools[i];
                    return InkWell(
                      onTap: t.onTap,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: semantic.cardSubtleBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: semantic.cardBorder),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: t.tint.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(t.icon, size: 17, color: t.tint),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                t.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: semantic.textPrimary,
                                  height: 1.15,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ToolActionRow extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final bool isLoading;
  final AppSemanticColors semantic;
  final VoidCallback onTap;

  const _ToolActionRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.isLoading,
    required this.semantic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: semantic.cardSubtleBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: semantic.cardBorder),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: semantic.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (isLoading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: tint,
                ),
              )
            else
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: semantic.textSecondary,
              ),
          ],
        ),
      ),
    );
  }
}
