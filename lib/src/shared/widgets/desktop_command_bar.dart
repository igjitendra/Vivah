import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_providers.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/shortcuts/shortcuts_sheet.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/utils/platform_capabilities.dart';
import '../../features/settings/services/desktop_auto_backup_service.dart';
import 'express_squish.dart';

/// Sleek top action toolbar rendered on Desktop & wide layouts (`>= 640dp`).
/// Provides 1-click PC access to New Received/Given entries, Events, Live Sync,
/// Auto-Backup Folder status, Refresh (`F5`), Fullscreen (`F11`), and Shortcuts (`F1`).
class DesktopCommandBar extends ConsumerWidget {
  final String currentPath;

  const DesktopCommandBar({
    super.key,
    required this.currentPath,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semantic = AppSemanticColors.of(context);
    final l10n = context.l10n;
    final backupState = ref.watch(desktopAutoBackupProvider);
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 960;

    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        border: Border(
          bottom: BorderSide(color: semantic.cardBorder, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Left: Search Shortcut & Auto-Backup Status
          _ToolbarActionPill(
            icon: Icons.search_rounded,
            label: compact ? '' : '${l10n.searchLedgerHint} (Ctrl+F)',
            tooltip: '${l10n.shortcutSearch} (Ctrl+F)',
            fgColor: semantic.textSecondary,
            bgColor: semantic.cardSubtleBg,
            borderColor: semantic.cardBorder,
            onTap: () => context.go('/bahi'),
          ),
          const SizedBox(width: 8),
          _ToolbarActionPill(
            icon: backupState.isRunning
                ? Icons.sync_rounded
                : (backupState.isConfigured
                    ? Icons.cloud_done_outlined
                    : Icons.create_new_folder_outlined),
            label: compact
                ? ''
                : (backupState.isRunning
                    ? (l10n.isEnglish ? 'Backing up...' : 'बैकअप हो रहा...')
                    : (backupState.isConfigured
                        ? (l10n.isEnglish ? 'Auto-Backup Ready' : 'ऑटो-बैकअप चालू')
                        : (l10n.isEnglish ? 'Set PC Backup' : 'PC बैकअप सेट करें'))),
            tooltip: backupState.isConfigured
                ? '${backupState.folderPath}\n${l10n.isEnglish ? "Click to run backup now" : "अभी बैकअप लेने के लिए क्लिक करें"}'
                : (l10n.isEnglish
                    ? 'Configure Auto-Backup Folder in Settings'
                    : 'सेटिंग्स में ऑटो-बैकअप फ़ोल्डर चुनें'),
            fgColor: backupState.isConfigured ? semantic.mila : semantic.textSecondary,
            bgColor: backupState.isConfigured
                ? semantic.milaContainer
                : semantic.cardSubtleBg,
            borderColor: backupState.isConfigured
                ? semantic.milaBorder
                : semantic.cardBorder,
            onTap: () async {
              if (!backupState.isConfigured) {
                context.push('/settings');
                return;
              }
              final path =
                  await ref.read(desktopAutoBackupProvider.notifier).runBackupNow();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      path != null
                          ? (l10n.isEnglish
                              ? 'Auto-backup saved: $path'
                              : 'ऑटो-बैकअप सेव हुआ: $path')
                          : (l10n.isEnglish
                              ? 'Auto-backup failed'
                              : 'ऑटो-बैकअप विफल रहा'),
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
          ),

          const Spacer(),

          // Right: Primary Entry Triggers + Utilities
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ToolbarActionPill(
                    icon: Icons.south_west_rounded,
                    label: compact ? '+' : l10n.recordMilaShort,
                    tooltip: '${l10n.newTransaction} — ${l10n.received}',
                    fgColor: semantic.mila,
                    bgColor: semantic.milaContainer,
                    borderColor: semantic.milaBorder,
                    onTap: () => context.push('/entry/new?direction=received'),
                  ),
                  const SizedBox(width: 6),
                  _ToolbarActionPill(
                    icon: Icons.north_east_rounded,
                    label: compact ? '-' : l10n.recordDiyaShort,
                    tooltip: '${l10n.newTransaction} — ${l10n.given}',
                    fgColor: semantic.diya,
                    bgColor: semantic.diyaContainer,
                    borderColor: semantic.diyaBorder,
                    onTap: () => context.push('/entry/new?direction=given'),
                  ),
                  const SizedBox(width: 6),
                  _ToolbarActionPill(
                    icon: Icons.event_available_rounded,
                    label: compact ? '' : l10n.quickActionEvent,
                    tooltip: l10n.quickActionEvent,
                    fgColor: semantic.primary,
                    bgColor: semantic.primary.withValues(alpha: 0.1),
                    borderColor: semantic.primary.withValues(alpha: 0.25),
                    onTap: () => context.push('/event/new'),
                  ),
                  const SizedBox(width: 6),
                  _ToolbarActionPill(
                    icon: Icons.devices_rounded,
                    label: compact ? '' : l10n.liveSyncTitle,
                    tooltip: l10n.liveSyncTitle,
                    fgColor: semantic.info,
                    bgColor: semantic.infoContainer,
                    borderColor: semantic.info.withValues(alpha: 0.25),
                    onTap: () => context.push('/sync'),
                  ),
                  const SizedBox(width: 8),
                  _ToolbarIconBtn(
                    icon: Icons.refresh_rounded,
                    tooltip: '${l10n.isEnglish ? "Refresh" : "रीफ़्रेश"} (F5)',
                    color: semantic.textSecondary,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      ref.invalidate(dashboardSummaryProvider);
                      ref.invalidate(entriesListProvider(null));
                      ref.invalidate(activeEventsListProvider);
                      ref.invalidate(activePeopleListProvider);
                      ref.invalidate(activeFamiliesListProvider);
                      ref.invalidate(familyProfileProvider);
                      ref.invalidate(pendingRemindersCountProvider);
                    },
                  ),
                  if (PlatformCapabilities.isDesktop)
                    _ToolbarIconBtn(
                      icon: Icons.fullscreen_rounded,
                      tooltip: l10n.isEnglish
                          ? 'Toggle Fullscreen (F11)'
                          : 'फ़ुलस्क्रीन (F11)',
                      color: semantic.textSecondary,
                      onTap: () => DesktopWindowService.toggleFullscreen(),
                    ),
                  _ToolbarIconBtn(
                    icon: Icons.keyboard_outlined,
                    tooltip: '${l10n.shortcutGuide} (F1)',
                    color: semantic.textSecondary,
                    onTap: () => ShortcutsSheet.show(context),
                  ),
                  _ToolbarIconBtn(
                    icon: Icons.settings_outlined,
                    tooltip: '${l10n.settingsTitle} (Ctrl+,)',
                    color: semantic.textSecondary,
                    onTap: () => context.push('/settings'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolbarActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final Color fgColor;
  final Color bgColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _ToolbarActionPill({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.fgColor,
    required this.bgColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: ExpressSquish(
          scale: 0.96,
          onTap: onTap,
          child: Container(
            height: 32,
            padding: EdgeInsets.symmetric(horizontal: label.isEmpty ? 9 : 11),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fgColor),
                if (label.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolbarIconBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _ToolbarIconBtn({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon, size: 19, color: color),
        visualDensity: VisualDensity.compact,
        splashRadius: 18,
      ),
    );
  }
}
