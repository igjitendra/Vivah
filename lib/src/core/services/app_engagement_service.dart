import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/app_providers.dart';
import '../../data/repositories/settings_repository.dart';
import '../../features/legal/presentation/legal_content.dart';
import '../utils/platform_capabilities.dart';
import 'native_platform_service.dart';

const String kVyavahaarVersionName = '1.0.17';
const int kVyavahaarBuildNumber = 18;
const String kVyavahaarAppVersion = 'v$kVyavahaarVersionName+$kVyavahaarBuildNumber';

const String kVyavahaarPlayStoreMarketUrl =
    'market://details?id=${LegalPublisherInfo.packageId}';
const String kVyavahaarPlayStoreWebUrl =
    'https://play.google.com/store/apps/details?id=${LegalPublisherInfo.packageId}';
const String kVyavahaarDesktopReleasesUrl =
    'https://github.com/igjitendra/Vivah/releases/latest';
const String kVyavahaarVersionFeedUrl =
    'https://vyavahaar.procsctools.in/version.json';

/// Minimum new work actions (entries / events / relatives / budget items created
/// while using the app) required before inviting the user for a Play Store review.
const int kReviewMinWorkActions = 3;
const Duration kReviewCooldownDuration = Duration(days: 14);

/// Parsed remote version manifest published at `vyavahaar.procsctools.in/version.json`.
class RemoteUpdateInfo {
  final String latestVersion;
  final int latestBuild;
  final int minSupportedBuild;
  final bool forceUpdate;
  final String playStoreUrl;
  final String desktopReleaseUrl;
  final String releaseNotesEn;
  final String releaseNotesHi;

  const RemoteUpdateInfo({
    required this.latestVersion,
    required this.latestBuild,
    this.minSupportedBuild = 1,
    this.forceUpdate = false,
    this.playStoreUrl = kVyavahaarPlayStoreWebUrl,
    this.desktopReleaseUrl = kVyavahaarDesktopReleasesUrl,
    this.releaseNotesEn = '',
    this.releaseNotesHi = '',
  });

  bool isUpdateAvailableFor(int currentBuild) => latestBuild > currentBuild;

  bool isMandatoryFor(int currentBuild) =>
      forceUpdate || currentBuild < minSupportedBuild;

  String localizedNotes(String languageCode) {
    if (languageCode == 'en') {
      return releaseNotesEn.isNotEmpty ? releaseNotesEn : releaseNotesHi;
    }
    return releaseNotesHi.isNotEmpty ? releaseNotesHi : releaseNotesEn;
  }

  static RemoteUpdateInfo? tryParseJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final version = decoded['latestVersion']?.toString().trim() ?? '';
      final buildRaw = decoded['latestBuild'];
      final build = buildRaw is int
          ? buildRaw
          : int.tryParse(buildRaw?.toString() ?? '') ?? 0;
      if (version.isEmpty || build <= 0) return null;

      final minRaw = decoded['minSupportedBuild'];
      final minBuild = minRaw is int
          ? minRaw
          : int.tryParse(minRaw?.toString() ?? '') ?? 1;

      return RemoteUpdateInfo(
        latestVersion: version,
        latestBuild: build,
        minSupportedBuild: minBuild,
        forceUpdate: decoded['forceUpdate'] == true,
        playStoreUrl: decoded['playStoreUrl']?.toString().trim().isNotEmpty == true
            ? decoded['playStoreUrl'].toString().trim()
            : kVyavahaarPlayStoreWebUrl,
        desktopReleaseUrl:
            decoded['desktopReleaseUrl']?.toString().trim().isNotEmpty == true
                ? decoded['desktopReleaseUrl'].toString().trim()
                : kVyavahaarDesktopReleasesUrl,
        releaseNotesEn: decoded['releaseNotesEn']?.toString().trim() ?? '',
        releaseNotesHi: decoded['releaseNotesHi']?.toString().trim() ?? '',
      );
    } catch (_) {
      return null;
    }
  }
}

typedef VersionFeedFetcher = Future<RemoteUpdateInfo?> Function();

/// Default non-blocking HTTPS fetcher with strict timeout and test-zone guard
/// so offline startup and automated tests never stall on network I/O.
Future<RemoteUpdateInfo?> fetchRemoteVersionFeed() async {
  if (kIsWeb || Zone.current[#test.declarer] != null) return null;
  final client = HttpClient();
  client.connectionTimeout = const Duration(seconds: 4);
  try {
    final uri = Uri.parse(
      '$kVyavahaarVersionFeedUrl?ts=${DateTime.now().millisecondsSinceEpoch ~/ 60000}',
    );
    final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
    req.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
    final resp = await req.close().timeout(const Duration(seconds: 4));
    if (resp.statusCode != 200) return null;
    final body = await resp.transform(utf8.decoder).join().timeout(
          const Duration(seconds: 4),
        );
    return RemoteUpdateInfo.tryParseJson(body);
  } catch (_) {
    return null;
  } finally {
    client.close(force: true);
  }
}

final versionFeedFetcherProvider = Provider<VersionFeedFetcher>((ref) {
  return fetchRemoteVersionFeed;
});

enum ReviewPromptStatus { none, later, feedback, rated }

class AppEngagementState {
  final int workActionsCount;
  final ReviewPromptStatus reviewStatus;
  final DateTime? lastReviewPromptAt;
  final int skippedUpdateBuild;
  final RemoteUpdateInfo? availableUpdate;
  final bool shouldShowReviewPopup;
  final bool shouldShowUpdatePopup;
  final bool isCheckingUpdate;

  const AppEngagementState({
    this.workActionsCount = 0,
    this.reviewStatus = ReviewPromptStatus.none,
    this.lastReviewPromptAt,
    this.skippedUpdateBuild = 0,
    this.availableUpdate,
    this.shouldShowReviewPopup = false,
    this.shouldShowUpdatePopup = false,
    this.isCheckingUpdate = false,
  });

  AppEngagementState copyWith({
    int? workActionsCount,
    ReviewPromptStatus? reviewStatus,
    DateTime? lastReviewPromptAt,
    int? skippedUpdateBuild,
    RemoteUpdateInfo? availableUpdate,
    bool clearAvailableUpdate = false,
    bool? shouldShowReviewPopup,
    bool? shouldShowUpdatePopup,
    bool? isCheckingUpdate,
  }) {
    return AppEngagementState(
      workActionsCount: workActionsCount ?? this.workActionsCount,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      lastReviewPromptAt: lastReviewPromptAt ?? this.lastReviewPromptAt,
      skippedUpdateBuild: skippedUpdateBuild ?? this.skippedUpdateBuild,
      availableUpdate:
          clearAvailableUpdate ? null : (availableUpdate ?? this.availableUpdate),
      shouldShowReviewPopup:
          shouldShowReviewPopup ?? this.shouldShowReviewPopup,
      shouldShowUpdatePopup:
          shouldShowUpdatePopup ?? this.shouldShowUpdatePopup,
      isCheckingUpdate: isCheckingUpdate ?? this.isCheckingUpdate,
    );
  }
}

/// Manages:
/// 1. Post-work Play Store rating eligibility (`>= 3` real actions + 14-day cooldown).
/// 2. Developer-controlled remote update checks (`version.json`) + Google Play In-App Updates.
class AppEngagementNotifier extends StateNotifier<AppEngagementState> {
  static const String _keyWorkCount = 'engagement_work_count';
  static const String _keyReviewStatus = 'engagement_review_status';
  static const String _keyLastReviewPrompt = 'engagement_last_review_prompt_at';
  static const String _keySkippedBuild = 'engagement_skipped_update_build';

  final SettingsRepository _settings;
  final VersionFeedFetcher _fetcher;
  final Future<String> Function({bool immediate}) _playUpdateChecker;
  final DateTime Function() _now;
  final int _currentBuild;

  int? _lastObservedSummaryTotal;
  int? _lastObservedBudgetTotal;
  bool _loaded = false;
  bool _sessionReviewShown = false;
  bool _sessionUpdateChecked = false;

  AppEngagementNotifier({
    required SettingsRepository settings,
    required VersionFeedFetcher fetcher,
    Future<String> Function({bool immediate})? playUpdateChecker,
    DateTime Function()? now,
    int currentBuild = kVyavahaarBuildNumber,
  })  : _settings = settings,
        _fetcher = fetcher,
        _playUpdateChecker =
            playUpdateChecker ?? NativePlatformService.checkPlayInAppUpdate,
        _now = now ?? DateTime.now,
        _currentBuild = currentBuild,
        super(const AppEngagementState());

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final countStr = await _settings.getSetting(_keyWorkCount);
      final statusStr = await _settings.getSetting(_keyReviewStatus);
      final lastIso = await _settings.getSetting(_keyLastReviewPrompt);
      final skipStr = await _settings.getSetting(_keySkippedBuild);

      final parsedStatus = switch (statusStr) {
        'later' => ReviewPromptStatus.later,
        'feedback' => ReviewPromptStatus.feedback,
        'rated' => ReviewPromptStatus.rated,
        _ => ReviewPromptStatus.none,
      };
      state = state.copyWith(
        workActionsCount: int.tryParse(countStr ?? '') ?? 0,
        reviewStatus: parsedStatus,
        lastReviewPromptAt:
            lastIso != null ? DateTime.tryParse(lastIso) : null,
        skippedUpdateBuild: int.tryParse(skipStr ?? '') ?? 0,
      );
    } catch (_) {}
  }

  /// Observes live database counts so any newly added transaction, event,
  /// relative, or budget item automatically counts toward review readiness.
  Future<void> observeSummaryCounts({
    required int entriesCount,
    required int eventsCount,
    required int peopleCount,
  }) async {
    await ensureLoaded();
    final total = entriesCount + eventsCount + peopleCount;
    final previous = _lastObservedSummaryTotal;
    _lastObservedSummaryTotal = total;
    if (previous != null && total > previous) {
      await recordWorkActions(delta: total - previous);
    }
  }

  Future<void> observeBudgetCounts(int totalBudgetItems) async {
    await ensureLoaded();
    final previous = _lastObservedBudgetTotal;
    _lastObservedBudgetTotal = totalBudgetItems;
    if (previous != null && totalBudgetItems > previous) {
      await recordWorkActions(delta: totalBudgetItems - previous);
    }
  }

  /// Increments persisted user work count and unlocks the review prompt when ready.
  Future<void> recordWorkActions({int delta = 1}) async {
    if (delta <= 0) return;
    await ensureLoaded();
    final nextCount = state.workActionsCount + delta;
    await _settings.setSetting(_keyWorkCount, nextCount.toString());

    final canShow = _isReviewEligible(
      workCount: nextCount,
      status: state.reviewStatus,
      lastPromptAt: state.lastReviewPromptAt,
    );
    state = state.copyWith(
      workActionsCount: nextCount,
      shouldShowReviewPopup: canShow && !_sessionReviewShown,
    );
  }

  bool _isReviewEligible({
    required int workCount,
    required ReviewPromptStatus status,
    required DateTime? lastPromptAt,
  }) {
    if (workCount < kReviewMinWorkActions) return false;
    if (status == ReviewPromptStatus.rated ||
        status == ReviewPromptStatus.feedback) {
      return false;
    }
    if (lastPromptAt != null &&
        _now().difference(lastPromptAt) < kReviewCooldownDuration) {
      return false;
    }
    return true;
  }

  void consumeReviewPopupTrigger() {
    _sessionReviewShown = true;
    if (state.shouldShowReviewPopup) {
      state = state.copyWith(shouldShowReviewPopup: false);
    }
  }

  Future<void> markReviewOutcome(ReviewPromptStatus outcome) async {
    await ensureLoaded();
    final nowIso = _now().toIso8601String();
    _sessionReviewShown = true;
    await _settings.setSetting(_keyReviewStatus, outcome.name);
    await _settings.setSetting(_keyLastReviewPrompt, nowIso);
    state = state.copyWith(
      reviewStatus: outcome,
      lastReviewPromptAt: DateTime.parse(nowIso),
      shouldShowReviewPopup: false,
    );
  }

  /// Checks both Google Play In-App Updates (on Android) and `version.json`.
  /// When [manual] is `true`, always shows the update dialog if newer build
  /// exists even if the user tapped "Later" earlier. Returns the [RemoteUpdateInfo]
  /// if a newer version was discovered.
  Future<RemoteUpdateInfo?> checkForUpdates({bool manual = false}) async {
    await ensureLoaded();
    if (!manual && _sessionUpdateChecked) return state.availableUpdate;
    _sessionUpdateChecked = true;

    state = state.copyWith(isCheckingUpdate: true);
    try {
      // 1. Trigger native Google Play Store In-App Update flow if distributed by Play.
      if (PlatformCapabilities.isAndroid) {
        final playStatus = await _playUpdateChecker(immediate: false);
        if (playStatus == 'started' || playStatus == 'completed') {
          state = state.copyWith(isCheckingUpdate: false);
          return null;
        }
      }

      // 2. Check developer remote manifest (`vyavahaar.procsctools.in/version.json`).
      final remote = await _fetcher();
      if (remote == null || !remote.isUpdateAvailableFor(_currentBuild)) {
        state = state.copyWith(
          isCheckingUpdate: false,
          clearAvailableUpdate: true,
          shouldShowUpdatePopup: false,
        );
        return null;
      }

      final mandatory = remote.isMandatoryFor(_currentBuild);
      final suppressed = !manual && !mandatory && state.skippedUpdateBuild == remote.latestBuild;
      state = state.copyWith(
        isCheckingUpdate: false,
        availableUpdate: remote,
        shouldShowUpdatePopup: !suppressed,
      );
      return remote;
    } catch (_) {
      state = state.copyWith(isCheckingUpdate: false);
      return null;
    }
  }

  void consumeUpdatePopupTrigger() {
    if (state.shouldShowUpdatePopup) {
      state = state.copyWith(shouldShowUpdatePopup: false);
    }
  }

  Future<void> skipUpdateBuild(int buildNumber) async {
    await ensureLoaded();
    await _settings.setSetting(_keySkippedBuild, buildNumber.toString());
    state = state.copyWith(
      skippedUpdateBuild: buildNumber,
      shouldShowUpdatePopup: false,
    );
  }
}

final appEngagementProvider =
    StateNotifierProvider<AppEngagementNotifier, AppEngagementState>((ref) {
  return AppEngagementNotifier(
    settings: ref.watch(settingsRepositoryProvider),
    fetcher: ref.watch(versionFeedFetcherProvider),
  );
});
