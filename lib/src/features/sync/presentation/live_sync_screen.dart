import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_semantic_colors.dart';
import '../../../core/utils/platform_capabilities.dart';
import '../services/local_sync_notifier.dart';

/// Offline multi-device live sync screen:
/// - Host: starts LAN/Hotspot WebSocket + HTTP Browser Counter Desk, displays QR & PIN.
/// - Join: scans Host QR or connects via IP:Port + PIN.
class LiveSyncScreen extends ConsumerStatefulWidget {
  const LiveSyncScreen({super.key});

  @override
  ConsumerState<LiveSyncScreen> createState() => _LiveSyncScreenState();
}

class _LiveSyncScreenState extends ConsumerState<LiveSyncScreen> {
  final _ipCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  @override
  void dispose() {
    _ipCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanAndJoin(AppLocalizations l10n) async {
    final scanned = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black,
      builder: (ctx) => _QrSyncScannerSheet(title: l10n.joinSyncBtn),
    );
    if (!mounted || scanned == null) return;

    final info = SyncPairingInfo.tryParse(scanned);
    if (info == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.syncInvalidQrOrPin)),
      );
      return;
    }

    final ok = await ref.read(localSyncProvider.notifier).joinHost(info);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.syncInvalidQrOrPin)),
      );
    }
  }

  Future<void> _connectManual(AppLocalizations l10n) async {
    final rawIp = _ipCtrl.text.trim();
    final pin = _pinCtrl.text.trim();
    if (rawIp.isEmpty || pin.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.syncInvalidQrOrPin)),
      );
      return;
    }

    String ip = rawIp;
    int port = 8765;
    if (rawIp.contains(':')) {
      final parts = rawIp.split(':');
      ip = parts.first.trim();
      port = int.tryParse(parts.last.trim()) ?? 8765;
    }

    final info = SyncPairingInfo(
      ip: ip,
      port: port,
      pin: pin,
      name: 'Vyavahaar Host',
    );
    final ok = await ref.read(localSyncProvider.notifier).joinHost(info);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.syncInvalidQrOrPin)),
      );
    }
  }

  void _copyText(String text, AppLocalizations l10n) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final semantic = AppSemanticColors.of(context);
    final syncState = ref.watch(localSyncProvider);
    final notifier = ref.read(localSyncProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.liveSyncTitle),
        actions: [
          if (syncState.isActive)
            IconButton(
              tooltip: l10n.syncNowBtn,
              onPressed: () => notifier.pushDeltaNow(fullSnapshot: true),
              icon: const Icon(Icons.sync_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _StatusCard(
            syncState: syncState,
            l10n: l10n,
            semantic: semantic,
            onSyncNow: () => notifier.pushDeltaNow(fullSnapshot: true),
            onStop: notifier.stopSync,
          ),
          if (syncState.errorMessage != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: semantic.diyaContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: semantic.diya.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded, color: semantic.diya, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.syncInvalidQrOrPin,
                      style: TextStyle(color: semantic.diya, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),

          // IDLE MODE: Host or Join
          if (syncState.role == SyncRole.idle) ...[
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: syncState.isConnecting
                        ? null
                        : () => notifier.startHost(),
                    icon: const Icon(Icons.wifi_tethering_rounded),
                    label: Text(l10n.hostSyncBtn),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: syncState.isConnecting
                        ? null
                        : () => _scanAndJoin(l10n),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: Text(l10n.joinSyncBtn),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: semantic.cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(Icons.lan_rounded, size: 18, color: semantic.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.manualConnectTitle,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _ipCtrl,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: l10n.hostIpHint,
                      prefixIcon: const Icon(Icons.router_rounded, size: 18),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _pinCtrl,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          decoration: InputDecoration(
                            labelText: l10n.syncPinLabel,
                            counterText: '',
                            prefixIcon: const Icon(Icons.pin_rounded, size: 18),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      FilledButton.tonal(
                        onPressed: syncState.isConnecting
                            ? null
                            : () => _connectManual(l10n),
                        child: syncState.isConnecting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(l10n.joinSyncBtn),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          // HOST MODE: QR + PIN + Computer Browser Desk URL + Connected Peers
          if (syncState.role == SyncRole.host &&
              syncState.pairingInfo != null) ...[
            _HostPairingCard(
              pairing: syncState.pairingInfo!,
              l10n: l10n,
              semantic: semantic,
              onCopyUrl: () => _copyText(syncState.pairingInfo!.browserUrl, l10n),
            ),
            const SizedBox(height: AppSpacing.md),
            _PeersCard(
              peers: syncState.peers,
              l10n: l10n,
              semantic: semantic,
            ),
          ],

          // CLIENT MODE: Connected Host Summary
          if (syncState.role == SyncRole.client) ...[
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: semantic.cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: semantic.mila.withValues(alpha: 0.4)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: semantic.milaContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.devices_rounded, color: semantic.mila),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          syncState.connectedHostName ?? 'Vyavahaar Host',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${syncState.hostIp ?? ''}:${syncState.hostPort ?? 8765}',
                          style: TextStyle(
                            color: semantic.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.check_circle_rounded, color: semantic.mila),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final LocalSyncState syncState;
  final AppLocalizations l10n;
  final AppSemanticColors semantic;
  final VoidCallback onSyncNow;
  final VoidCallback onStop;

  const _StatusCard({
    required this.syncState,
    required this.l10n,
    required this.semantic,
    required this.onSyncNow,
    required this.onStop,
  });

  @override
  Widget build(BuildContext context) {
    final active = syncState.isActive;
    final badgeText = !active
        ? l10n.liveSyncSubtitle
        : syncState.peers.isNotEmpty
            ? l10n.syncConnectedBadge(syncState.peers.length)
            : (syncState.role == SyncRole.host
                ? l10n.syncHostWaiting
                : l10n.syncConnectedBadge(1));

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: active ? semantic.milaContainer : semantic.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active
              ? semantic.mila.withValues(alpha: 0.45)
              : semantic.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (active ? semantic.mila : semantic.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  active ? Icons.sync_rounded : Icons.devices_other_rounded,
                  color: active ? semantic.mila : semantic.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      syncState.deviceName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      badgeText,
                      style: TextStyle(
                        color: active ? semantic.mila : semantic.textSecondary,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (syncState.totalSyncedRecords > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: semantic.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${syncState.totalSyncedRecords}',
                    style: TextStyle(
                      color: semantic.primary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          if (active) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onSyncNow,
                    icon: const Icon(Icons.sync_rounded, size: 18),
                    label: Text(l10n.syncNowBtn),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onStop,
                    icon: Icon(
                      Icons.link_off_rounded,
                      size: 18,
                      color: semantic.diya,
                    ),
                    label: Text(
                      l10n.stopSyncBtn,
                      style: TextStyle(color: semantic.diya),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _HostPairingCard extends StatelessWidget {
  final SyncPairingInfo pairing;
  final AppLocalizations l10n;
  final AppSemanticColors semantic;
  final VoidCallback onCopyUrl;

  const _HostPairingCard({
    required this.pairing,
    required this.l10n,
    required this.semantic,
    required this.onCopyUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: semantic.cardBorder),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: semantic.cardBorder),
            ),
            child: QrImageView(
              data: pairing.toQrPayload(),
              size: 176,
              backgroundColor: Colors.white,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _InfoPill(
                icon: Icons.router_rounded,
                label: '${pairing.ip}:${pairing.port}',
                semantic: semantic,
              ),
              _InfoPill(
                icon: Icons.pin_rounded,
                label: '${l10n.syncPinLabel}: ${pairing.pin}',
                semantic: semantic,
                highlight: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onCopyUrl,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: semantic.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: semantic.primary.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.computer_rounded, size: 18, color: semantic.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.browserDeskLinkLabel,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: semantic.primary,
                          ),
                        ),
                        Text(
                          pairing.browserUrl,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.copy_rounded, size: 16, color: semantic.primary),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final AppSemanticColors semantic;
  final bool highlight;

  const _InfoPill({
    required this.icon,
    required this.label,
    required this.semantic,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? semantic.mila : semantic.textPrimary;
    final bg = highlight
        ? semantic.milaContainer
        : semantic.primary.withValues(alpha: 0.08);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _PeersCard extends StatelessWidget {
  final List<ConnectedSyncPeer> peers;
  final AppLocalizations l10n;
  final AppSemanticColors semantic;

  const _PeersCard({
    required this.peers,
    required this.l10n,
    required this.semantic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: semantic.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: semantic.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.devices_rounded, size: 18, color: semantic.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.pairedDevicesTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                '${peers.length}',
                style: TextStyle(
                  color: semantic.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          if (peers.isEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.syncHostWaiting,
              style: TextStyle(color: semantic.textSecondary, fontSize: 12),
            ),
          ] else ...[
            const SizedBox(height: 8),
            for (final p in peers) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    p.isBrowser
                        ? Icons.computer_rounded
                        : Icons.smartphone_rounded,
                    size: 18,
                    color: semantic.mila,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  Icon(Icons.circle, size: 8, color: semantic.mila),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _QrSyncScannerSheet extends StatefulWidget {
  final String title;

  const _QrSyncScannerSheet({required this.title});

  @override
  State<_QrSyncScannerSheet> createState() => _QrSyncScannerSheetState();
}

class _QrSyncScannerSheetState extends State<_QrSyncScannerSheet> {
  MobileScannerController? _controller;
  final TextEditingController _pasteCtrl = TextEditingController();
  bool _handled = false;

  @override
  void initState() {
    super.initState();
    if (PlatformCapabilities.supportsCameraQrScanner) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        formats: const [BarcodeFormat.qrCode],
      );
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _pasteCtrl.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _handled = true;
        Navigator.of(context).pop(raw.trim());
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      final semantic = AppSemanticColors.of(context);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      color: semantic.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pasteCtrl,
              maxLines: 3,
              minLines: 2,
              decoration: InputDecoration(
                hintText: 'ws://192.168.x.x:port or Sync QR text',
                filled: true,
                fillColor: semantic.cardSubtleBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: semantic.cardBorder),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final data = await Clipboard.getData(Clipboard.kTextPlain);
                      final txt = data?.text?.trim() ?? '';
                      if (txt.isNotEmpty) {
                        _pasteCtrl.text = txt;
                      }
                    },
                    icon: const Icon(Icons.content_paste_rounded, size: 18),
                    label: const Text('Paste'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      final val = _pasteCtrl.text.trim();
                      if (val.isNotEmpty) {
                        Navigator.of(context).pop(val);
                      }
                    },
                    icon: const Icon(Icons.link_rounded, size: 18),
                    label: const Text('Connect'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final height = MediaQuery.sizeOf(context).height * 0.72;
    return SizedBox(
      height: height,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.black,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => controller.toggleTorch(),
                  icon: const Icon(Icons.flash_on_rounded, color: Colors.white),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ],
            ),
          ),
          Expanded(
            child: MobileScanner(
              controller: controller,
              onDetect: _onDetect,
            ),
          ),
        ],
      ),
    );
  }
}
