import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../app/app_providers.dart';
import '../../../data/database/app_database.dart';
import '../../budget/presentation/budget_providers.dart';
import '../../people/data/people_organizer_repository.dart';
import '../data/sync_repository.dart';
import 'browser_desk_html.dart';

enum SyncRole { idle, host, client }

class ConnectedSyncPeer {
  final String id;
  final String name;
  final String connectedAtIso;
  final bool isBrowser;

  const ConnectedSyncPeer({
    required this.id,
    required this.name,
    required this.connectedAtIso,
    this.isBrowser = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'connectedAt': connectedAtIso,
        'isBrowser': isBrowser,
      };

  factory ConnectedSyncPeer.fromJson(Map<String, dynamic> json) =>
      ConnectedSyncPeer(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'Device',
        connectedAtIso: json['connectedAt']?.toString() ?? '',
        isBrowser: json['isBrowser'] == true,
      );
}

class SyncPairingInfo {
  final String ip;
  final int port;
  final String pin;
  final String name;

  const SyncPairingInfo({
    required this.ip,
    required this.port,
    required this.pin,
    required this.name,
  });

  String toQrPayload() => jsonEncode({
        't': 'vya_sync',
        'ip': ip,
        'port': port,
        'pin': pin,
        'name': name,
      });

  String get browserUrl => 'http://$ip:$port/?pin=$pin';

  static SyncPairingInfo? tryParse(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // 1. JSON payload from QR
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map && decoded['t'] == 'vya_sync') {
        final ip = decoded['ip']?.toString().trim() ?? '';
        final port = (decoded['port'] as num?)?.toInt() ?? 8765;
        final pin = decoded['pin']?.toString().trim() ?? '';
        final name = decoded['name']?.toString().trim() ?? 'Vyavahaar';
        if (ip.isNotEmpty && pin.isNotEmpty) {
          return SyncPairingInfo(ip: ip, port: port, pin: pin, name: name);
        }
      }
    } catch (_) {}

    // 2. Browser URL format: http://192.168.43.1:8765/?pin=1234
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.host.isNotEmpty) {
      final pin = uri.queryParameters['pin'] ?? '';
      if (pin.isNotEmpty) {
        return SyncPairingInfo(
          ip: uri.host,
          port: uri.hasPort ? uri.port : 8765,
          pin: pin,
          name: 'Vyavahaar Host',
        );
      }
    }
    return null;
  }
}

class LocalSyncState {
  final SyncRole role;
  final bool isConnecting;
  final String deviceId;
  final String deviceName;
  final String? hostIp;
  final int? hostPort;
  final String? pairingPin;
  final String? connectedHostName;
  final List<ConnectedSyncPeer> peers;
  final int totalSyncedRecords;
  final String? lastSyncIso;
  final String? errorMessage;

  const LocalSyncState({
    this.role = SyncRole.idle,
    this.isConnecting = false,
    this.deviceId = '',
    this.deviceName = 'Vyavahaar',
    this.hostIp,
    this.hostPort,
    this.pairingPin,
    this.connectedHostName,
    this.peers = const [],
    this.totalSyncedRecords = 0,
    this.lastSyncIso,
    this.errorMessage,
  });

  bool get isActive => role != SyncRole.idle;

  SyncPairingInfo? get pairingInfo {
    if (role != SyncRole.host ||
        hostIp == null ||
        hostPort == null ||
        pairingPin == null) {
      return null;
    }
    return SyncPairingInfo(
      ip: hostIp!,
      port: hostPort!,
      pin: pairingPin!,
      name: deviceName,
    );
  }

  LocalSyncState copyWith({
    SyncRole? role,
    bool? isConnecting,
    String? deviceId,
    String? deviceName,
    String? hostIp,
    int? hostPort,
    String? pairingPin,
    String? connectedHostName,
    List<ConnectedSyncPeer>? peers,
    int? totalSyncedRecords,
    String? lastSyncIso,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LocalSyncState(
      role: role ?? this.role,
      isConnecting: isConnecting ?? this.isConnecting,
      deviceId: deviceId ?? this.deviceId,
      deviceName: deviceName ?? this.deviceName,
      hostIp: hostIp ?? this.hostIp,
      hostPort: hostPort ?? this.hostPort,
      pairingPin: pairingPin ?? this.pairingPin,
      connectedHostName: connectedHostName ?? this.connectedHostName,
      peers: peers ?? this.peers,
      totalSyncedRecords: totalSyncedRecords ?? this.totalSyncedRecords,
      lastSyncIso: lastSyncIso ?? this.lastSyncIso,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class _ServerPeerSession {
  final ConnectedSyncPeer info;
  final WebSocket socket;

  _ServerPeerSession({required this.info, required this.socket});
}

/// Manages real-time offline multi-device LAN/Hotspot sync via HttpServer + WebSocket
/// plus an embedded Computer Browser Counter Desk.
class LocalSyncNotifier extends StateNotifier<LocalSyncState> {
  final Ref _ref;
  AppDatabase get _db => _ref.read(databaseProvider);
  SyncRepository? _cachedRepo;
  SyncRepository get _syncRepo => _cachedRepo ??= SyncRepository(_db);

  HttpServer? _server;
  final Map<String, _ServerPeerSession> _serverClients = {};
  WebSocket? _clientSocket;
  StreamSubscription? _clientSub;

  final List<StreamSubscription> _dbWatchSubs = [];
  Timer? _debounceTimer;
  Timer? _reconnectTimer;
  SyncPairingInfo? _lastTarget;

  bool _isApplyingRemote = false;
  bool _disposed = false;
  String? _lastPushedIso;

  LocalSyncNotifier(this._ref)
      : super(LocalSyncState(
          deviceId: const Uuid().v4(),
          deviceName: _defaultDeviceLabel(),
        ));

  static String _defaultDeviceLabel() {
    if (Platform.isAndroid) return 'Android Phone';
    if (Platform.isWindows) return 'Windows PC';
    if (Platform.isLinux) return 'Linux PC';
    if (Platform.isMacOS) return 'Mac';
    return 'Vyavahaar';
  }

  /// Finds the best local Wi-Fi or Hotspot IPv4 address.
  static Future<String> resolveLocalIpv4() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      String? hotspotIp;
      String? lanIp;
      String? fallbackIp;

      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final ip = addr.address;
          if (ip.startsWith('127.')) continue;
          fallbackIp ??= ip;
          if (ip.startsWith('192.168.43.') || ip.startsWith('192.168.')) {
            hotspotIp ??= ip;
          } else if (ip.startsWith('10.') || ip.startsWith('172.')) {
            lanIp ??= ip;
          }
        }
      }
      return hotspotIp ?? lanIp ?? fallbackIp ?? '127.0.0.1';
    } catch (_) {
      return '127.0.0.1';
    }
  }

  String _generatePin() {
    final rnd = Random.secure();
    return (1000 + rnd.nextInt(9000)).toString();
  }

  /// Starts Host Server + Computer Browser Desk on local Wi-Fi / Hotspot.
  Future<void> startHost({int preferredPort = 8765, String? bindIp}) async {
    await stopSync();
    state = state.copyWith(isConnecting: true, clearError: true);

    try {
      HttpServer server;
      try {
        server = await HttpServer.bind(InternetAddress.anyIPv4, preferredPort);
      } catch (_) {
        server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      }
      _server = server;

      final ip = bindIp ?? await resolveLocalIpv4();
      final pin = _generatePin();
      final famProfile = await _ref.read(familyProfileRepositoryProvider).getFamilyProfile();
      final hostName = famProfile.familyName.trim().isNotEmpty
          ? famProfile.familyName.trim()
          : _defaultDeviceLabel();

      _lastPushedIso = DateTime.now().toIso8601String();
      _startDbWatchers();

      server.listen(_handleHttpRequest);

      state = state.copyWith(
        role: SyncRole.host,
        isConnecting: false,
        deviceName: hostName,
        hostIp: ip,
        hostPort: server.port,
        pairingPin: pin,
        peers: const [],
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        role: SyncRole.idle,
        isConnecting: false,
        errorMessage: e.toString(),
      );
    }
  }

  Future<void> _handleHttpRequest(HttpRequest req) async {
    try {
      final path = req.uri.path;
      final reqPin = req.uri.queryParameters['pin'] ?? '';
      final expectedPin = state.pairingPin ?? '';

      if (path == '/ws') {
        if (reqPin != expectedPin) {
          req.response.statusCode = HttpStatus.unauthorized;
          await req.response.close();
          return;
        }
        final ws = await WebSocketTransformer.upgrade(req);
        final peerId = req.uri.queryParameters['deviceId'] ?? const Uuid().v4();
        final peerName = req.uri.queryParameters['deviceName'] ?? 'Device';
        final isBrowser = peerId.startsWith('browser_');
        await _attachServerPeer(ws, peerId, peerName, isBrowser);
        return;
      }

      if (path == '/' || path == '/index.html') {
        req.response.headers.contentType = ContentType.html;
        req.response.write(buildBrowserDeskHtml(pin: reqPin == expectedPin ? expectedPin : reqPin));
        await req.response.close();
        return;
      }

      if (reqPin != expectedPin) {
        req.response.statusCode = HttpStatus.unauthorized;
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({'error': 'Invalid PIN'}));
        await req.response.close();
        return;
      }

      if (path == '/api/feed' && req.method == 'GET') {
        final feed = await _syncRepo.buildBrowserDeskFeed();
        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode(feed));
        await req.response.close();
        return;
      }

      if (path == '/api/entry' && req.method == 'POST') {
        final bodyStr = await utf8.decoder.bind(req).join();
        final data = jsonDecode(bodyStr) as Map<String, dynamic>;
        final name = data['personName']?.toString().trim() ?? '';
        final amount = (data['amountRupees'] as num?)?.toInt() ?? 0;
        if (name.isEmpty || amount <= 0) {
          req.response.statusCode = HttpStatus.badRequest;
          await req.response.close();
          return;
        }

        await _syncRepo.createBrowserDeskEntry(
          personName: name,
          village: data['village']?.toString(),
          phone: data['phone']?.toString(),
          eventId: data['eventId']?.toString(),
          direction: data['direction']?.toString() ?? 'received',
          amountRupees: amount,
          notes: data['notes']?.toString(),
        );
        _invalidateUiProviders();
        await pushDeltaNow();

        req.response.headers.contentType = ContentType.json;
        req.response.write(jsonEncode({'ok': true}));
        await req.response.close();
        return;
      }

      req.response.statusCode = HttpStatus.notFound;
      await req.response.close();
    } catch (_) {
      try {
        req.response.statusCode = HttpStatus.internalServerError;
        await req.response.close();
      } catch (_) {}
    }
  }

  Future<void> _attachServerPeer(
    WebSocket ws,
    String peerId,
    String peerName,
    bool isBrowser,
  ) async {
    final peer = ConnectedSyncPeer(
      id: peerId,
      name: peerName,
      connectedAtIso: DateTime.now().toIso8601String(),
      isBrowser: isBrowser,
    );
    _serverClients[peerId] = _ServerPeerSession(info: peer, socket: ws);
    _syncPeerListState();

    // Send initial full snapshot to app clients
    if (!isBrowser) {
      final snapshot = await _syncRepo.exportPayload(
        sourceDeviceId: state.deviceId,
      );
      ws.add(jsonEncode({
        'type': 'hello',
        'hostName': state.deviceName,
        'peers': _serverClients.values.map((s) => s.info.toJson()).toList(),
        'payload': snapshot,
      }));
    } else {
      ws.add(jsonEncode({'type': 'refresh'}));
    }

    _broadcastPeersList();

    ws.listen(
      (raw) async {
        if (raw is! String) return;
        try {
          final msg = jsonDecode(raw);
          if (msg is! Map<String, dynamic>) return;
          if (msg['type'] == 'delta' && msg['payload'] is Map) {
            final payload = Map<String, dynamic>.from(msg['payload'] as Map);
            final applied = await _applyIncomingPayload(payload);
            // Forward delta to all other app peers + notify browsers
            _broadcastToServerPeers(
              rawMessage: jsonEncode({'type': 'delta', 'payload': payload}),
              excludePeerId: peerId,
              notifyBrowsers: applied > 0,
            );
          }
        } catch (_) {}
      },
      onDone: () {
        _serverClients.remove(peerId);
        _syncPeerListState();
        _broadcastPeersList();
      },
      onError: (_) {
        _serverClients.remove(peerId);
        _syncPeerListState();
        _broadcastPeersList();
      },
    );
  }

  void _syncPeerListState() {
    if (_disposed) return;
    state = state.copyWith(
      peers: _serverClients.values.map((s) => s.info).toList(),
    );
  }

  void _broadcastPeersList() {
    final peersJson = _serverClients.values.map((s) => s.info.toJson()).toList();
    final msg = jsonEncode({'type': 'peers', 'peers': peersJson});
    for (final s in _serverClients.values) {
      if (!s.info.isBrowser) {
        try {
          s.socket.add(msg);
        } catch (_) {}
      }
    }
  }

  void _broadcastToServerPeers({
    required String rawMessage,
    String? excludePeerId,
    bool notifyBrowsers = true,
  }) {
    for (final entry in _serverClients.entries) {
      if (entry.key == excludePeerId) continue;
      try {
        if (entry.value.info.isBrowser) {
          if (notifyBrowsers) {
            entry.value.socket.add(jsonEncode({'type': 'refresh'}));
          }
        } else {
          entry.value.socket.add(rawMessage);
        }
      } catch (_) {}
    }
  }

  /// Connects as a Client device to a Host via QR pairing payload or IP:Port + PIN.
  Future<bool> joinHost(SyncPairingInfo target, {String? customName}) async {
    await stopSync();
    _lastTarget = target;
    state = state.copyWith(
      isConnecting: true,
      deviceName: customName ?? state.deviceName,
      clearError: true,
    );

    return _connectClient(target);
  }

  Future<bool> _connectClient(SyncPairingInfo target) async {
    try {
      final uri = Uri(
        scheme: 'ws',
        host: target.ip,
        port: target.port,
        path: '/ws',
        queryParameters: {
          'pin': target.pin,
          'deviceId': state.deviceId,
          'deviceName': state.deviceName,
        },
      );
      final ws = await WebSocket.connect(uri.toString())
          .timeout(const Duration(seconds: 6));
      _clientSocket = ws;
      _lastPushedIso = DateTime.now().toIso8601String();
      _startDbWatchers();

      state = state.copyWith(
        role: SyncRole.client,
        isConnecting: false,
        hostIp: target.ip,
        hostPort: target.port,
        pairingPin: target.pin,
        connectedHostName: target.name,
        clearError: true,
      );

      // Push initial local snapshot to Host so Host & peers receive our entries
      final localSnapshot =
          await _syncRepo.exportPayload(sourceDeviceId: state.deviceId);
      ws.add(jsonEncode({'type': 'delta', 'payload': localSnapshot}));

      _clientSub = ws.listen(
        (raw) async {
          if (raw is! String) return;
          try {
            final msg = jsonDecode(raw);
            if (msg is! Map<String, dynamic>) return;
            final type = msg['type']?.toString();
            if ((type == 'hello' || type == 'delta') && msg['payload'] is Map) {
              if (msg['hostName'] != null && !_disposed) {
                state = state.copyWith(
                    connectedHostName: msg['hostName'].toString());
              }
              await _applyIncomingPayload(
                  Map<String, dynamic>.from(msg['payload'] as Map));
            }
            if (msg['peers'] is List && !_disposed) {
              final peers = (msg['peers'] as List)
                  .whereType<Map>()
                  .map((m) =>
                      ConnectedSyncPeer.fromJson(Map<String, dynamic>.from(m)))
                  .toList();
              state = state.copyWith(peers: peers);
            }
          } catch (_) {}
        },
        onDone: _scheduleClientReconnect,
        onError: (_) => _scheduleClientReconnect(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        role: SyncRole.idle,
        isConnecting: false,
        errorMessage: e.toString(),
      );
      return false;
    }
  }

  void _scheduleClientReconnect() {
    if (_disposed || state.role != SyncRole.client || _lastTarget == null) {
      return;
    }
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 4), () {
      if (!_disposed && state.role == SyncRole.client && _lastTarget != null) {
        _connectClient(_lastTarget!);
      }
    });
  }

  Future<int> _applyIncomingPayload(Map<String, dynamic> payload) async {
    _isApplyingRemote = true;
    try {
      final applied = await _syncRepo.mergePayload(payload);
      if (applied > 0 && !_disposed) {
        state = state.copyWith(
          totalSyncedRecords: state.totalSyncedRecords + applied,
          lastSyncIso: DateTime.now().toIso8601String(),
        );
        _invalidateUiProviders();
      }
      // Flush Drift stream notifications triggered by the merge transaction
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return applied;
    } finally {
      _isApplyingRemote = false;
    }
  }

  void _startDbWatchers() {
    _stopDbWatchers();
    for (final stream in [
      _db.select(_db.entries).watch(),
      _db.select(_db.people).watch(),
      _db.select(_db.events).watch(),
      _db.select(_db.families).watch(),
      _db.select(_db.reminders).watch(),
    ]) {
      _dbWatchSubs.add(stream.listen((_) {
        if (_isApplyingRemote || state.role == SyncRole.idle) return;
        _debounceTimer?.cancel();
        _debounceTimer = Timer(const Duration(milliseconds: 300), () {
          if (!_isApplyingRemote) pushDeltaNow();
        });
      }));
    }
  }

  void _stopDbWatchers() {
    _debounceTimer?.cancel();
    for (final sub in _dbWatchSubs) {
      sub.cancel();
    }
    _dbWatchSubs.clear();
  }

  /// Manually or automatically pushes local changes since last sync.
  Future<void> pushDeltaNow({bool fullSnapshot = false}) async {
    if (state.role == SyncRole.idle) return;
    final since = fullSnapshot ? null : _lastPushedIso;
    final nowIso = DateTime.now()
        .subtract(const Duration(seconds: 2))
        .toIso8601String();
    final payload = await _syncRepo.exportPayload(
      sinceIso: since,
      sourceDeviceId: state.deviceId,
    );
    _lastPushedIso = nowIso;

    final tables = payload['tables'] as Map?;
    final hasAny = (tables != null && tables.isNotEmpty) ||
        payload['familyProfile'] != null ||
        payload['organizerFolders'] != null;
    if (!hasAny) return;

    final encoded = jsonEncode({'type': 'delta', 'payload': payload});
    if (state.role == SyncRole.host) {
      _broadcastToServerPeers(rawMessage: encoded, notifyBrowsers: true);
    } else if (state.role == SyncRole.client) {
      try {
        _clientSocket?.add(encoded);
      } catch (_) {}
    }

    if (!_disposed) {
      state = state.copyWith(lastSyncIso: DateTime.now().toIso8601String());
    }
  }

  void _invalidateUiProviders() {
    _ref.invalidate(dashboardSummaryProvider);
    _ref.invalidate(entriesListProvider);
    _ref.invalidate(activePeopleListProvider);
    _ref.invalidate(activeEventsListProvider);
    _ref.invalidate(activeFamiliesListProvider);
    _ref.invalidate(familyProfileProvider);
    _ref.invalidate(budgetDashboardProvider);
    _ref.invalidate(peopleOrganizerProvider);
  }

  Future<void> stopSync() async {
    _reconnectTimer?.cancel();
    _lastTarget = null;
    _stopDbWatchers();

    await _clientSub?.cancel();
    _clientSub = null;
    try {
      await _clientSocket?.close();
    } catch (_) {}
    _clientSocket = null;

    for (final s in _serverClients.values) {
      try {
        await s.socket.close();
      } catch (_) {}
    }
    _serverClients.clear();

    try {
      await _server?.close(force: true);
    } catch (_) {}
    _server = null;

    if (!_disposed) {
      state = LocalSyncState(
        deviceId: state.deviceId,
        deviceName: state.deviceName,
        totalSyncedRecords: state.totalSyncedRecords,
      );
    }
  }

  @override
  void dispose() {
    _disposed = true;
    stopSync();
    super.dispose();
  }
}

final localSyncProvider =
    StateNotifierProvider<LocalSyncNotifier, LocalSyncState>((ref) {
  return LocalSyncNotifier(ref);
});
