import 'dart:convert';
import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../provider/videodownloadprovider.dart';
import '../model/offline_episode_identity.dart';
import '../utils/constant.dart';

/// Only a completed encrypted Hive item is an offline download. The native
/// worker persists network bytes; this journal persists enough information to
/// finish the container conversion, encryption and Hive transaction on restart.
class PendingOfflineDownload {
  final String owner;
  final String kind;
  final int mediaId;
  final String url;
  final Map<String, dynamic> content;
  final Map<String, dynamic>? episode;
  final int seasonPosition;
  final int episodePosition;

  const PendingOfflineDownload({
    required this.owner,
    required this.kind,
    required this.mediaId,
    required this.url,
    required this.content,
    this.episode,
    this.seasonPosition = 0,
    this.episodePosition = 0,
  });

  void validateIdentity() {
    if (kind == 'episode') {
      if (episode == null) throw StateError('Offline episode identity is missing');
      validateOfflineEpisode(content: content, episode: episode!,
          seasonPosition: seasonPosition, mediaId: mediaId, url: url);
    }
  }

  String get key => '$owner|$kind|$mediaId';

  void validateNativeUrl(String nativeUrl) {
    validateIdentity();
    if (nativeUrl != url) throw StateError('Native task media does not match offline journal');
  }

  /// Human-readable notification title, not the private task filename.
  String get displayTitle {
    final title = (content['name'] ?? '$kind $mediaId').toString().trim();
    final episodeTitle = (episode?['name'] ?? 'Episode ${episodePosition + 1}').toString().trim();
    final value = (kind == 'episode' ? '$title • $episodeTitle' : title)
        .replaceAll(RegExp(r'[\r\n\t]'), ' ').trim();
    return value.length > 72 ? '${value.substring(0, 72)}…' : value;
  }

  /// Stable across process death and distinct between profiles and media types.
  String get taskId =>
      'enj_${owner.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_')}_${kind}_$mediaId';

  Map<String, dynamic> toJson() => {
    'owner': owner,
    'kind': kind,
    'mediaId': mediaId,
    'url': url,
    'content': content,
    'episode': episode,
    'seasonPosition': seasonPosition,
    'episodePosition': episodePosition,
  };

  factory PendingOfflineDownload.fromJson(Map<String, dynamic> json) =>
      PendingOfflineDownload(
        owner: json['owner'] as String,
        kind: json['kind'] as String,
        mediaId: json['mediaId'] as int,
        url: json['url'] as String,
        content: Map<String, dynamic>.from(json['content'] as Map),
        episode: json['episode'] == null
            ? null
            : Map<String, dynamic>.from(json['episode'] as Map),
        seasonPosition: (json['seasonPosition'] as int?) ?? 0,
        episodePosition: (json['episodePosition'] as int?) ?? 0,
      );
}

class PendingSeasonDownload {
  final String owner;
  final int showId;
  final int seasonPosition;
  final Map<String, dynamic> content;
  final List<Map<String, dynamic>> episodes;

  const PendingSeasonDownload({
    required this.owner,
    required this.showId,
    required this.seasonPosition,
    required this.content,
    required this.episodes,
  });

  String get key => '$owner|season|$showId|$seasonPosition';

  Map<String, dynamic> toJson() => {
    'owner': owner,
    'showId': showId,
    'seasonPosition': seasonPosition,
    'content': content,
    'episodes': episodes,
  };

  factory PendingSeasonDownload.fromJson(Map<String, dynamic> json) =>
      PendingSeasonDownload(
        owner: json['owner'] as String,
        showId: json['showId'] as int,
        seasonPosition: json['seasonPosition'] as int,
        content: Map<String, dynamic>.from(json['content'] as Map),
        episodes: (json['episodes'] as List)
            .map((value) => Map<String, dynamic>.from(value as Map))
            .toList(),
      );
}

/// Journal writes are serialized to prevent two simultaneous taps from
/// replacing one another's pending jobs in SharedPreferences.
class PersistentOfflineDownloads {
  PersistentOfflineDownloads._();
  static final PersistentOfflineDownloads instance =
      PersistentOfflineDownloads._();

  static const _jobsPreference = 'enjogere_pending_downloads_v1';
  static const _seasonsPreference = 'enjogere_pending_seasons_v1';

  /// Transfer one episode at a time to protect low-memory phones and respect
  /// the user's sequential download option. Native holding-queue remains durable.
  static const int sequentialTransferConcurrency = 1;
  static const transferGroup = 'enjogerere_offline_v1';
  static const _saveNotificationChannel =
      MethodChannel('com.enjogerere.app/offline_save_notification');
  final _savingNotifications = <String>{};

  final Set<String> _running = <String>{};
  Future<void> _writes = Future<void>.value();
  Future<void>? _startup;

  // Exactly the same account/profile suffix used by HiveService's boxes.
  String get currentOwner => Constant.userID == null
      ? ''
      : '_${Constant.userID}${Constant.userIsKid == true ? '_KID' : ''}';

  Future<void> initialize() {
    if (kIsWeb) return Future<void>.value();
    return _startup ??= _startNative();
  }

  Future<void> requestProgressNotifications() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final permissions = FileDownloader().permissions;
      const permission = PermissionType.notifications;
      if (await permissions.status(permission) == PermissionStatus.undetermined) {
        await permissions.request(permission);
      }
    } catch (error) {
      // Android notification availability must not block the transfer.
      debugPrint('Download notification permission unavailable: ${error.runtimeType}');
    }
  }

  Future<bool> progressNotificationsEnabled() =>
      _sendSaveNotification('notificationsEnabled');

  Future<bool> openProgressNotificationSettings() =>
      _sendSaveNotification('openNotificationSettings');

  static String transferLabel(TaskStatus? status, double? progress) => switch (status) {
    TaskStatus.running => progress != null && progress.isFinite && progress >= 0
        ? 'Downloading… ${(progress.clamp(0, 1) * 90).floor()}%' : 'Downloading…',
    TaskStatus.enqueued || TaskStatus.waitingToRetry => 'Queued for download',
    TaskStatus.paused => 'Paused',
    TaskStatus.complete => 'Finishing your download…',
    TaskStatus.failed || TaskStatus.notFound => 'Download interrupted',
    TaskStatus.canceled => 'Download canceled',
    null => 'Checking download state…',
  };

  Future<void> _startNative() async {
    await _sendSaveNotification('clearStaleSaving');
    // Do not auto-clean completed native records: an app kill may happen after
    // download completion but before local encryption/Hive publishing.
    // Avoid the short WorkManager background window for large movie downloads,
    // protect staging from Android cache eviction, and avoid saturating phones
    // with six simultaneous episode transfers. Native holding queue persists.
    await FileDownloader().configure(
      globalConfig: [
        (Config.runInForeground, true),
        (Config.useCacheDir, Config.never),
        (Config.holdingQueue, (sequentialTransferConcurrency, null, null)),
      ],
    );
    // Register the notification policy before resuming persisted tasks.
    // Individual notifications expose native Pause / Resume / Cancel actions.
    // With one active native transfer, the shade stays uncluttered. Group
    // summary notifications cannot expose per-transfer controls.
    FileDownloader().configureNotification(
      running: const TaskNotification(
        'Enjogerere • {displayName}',
        'Downloading {progress}',
      ),
      paused: const TaskNotification(
        'Paused • {displayName}',
        'Tap Resume below to continue',
      ),
      error: const TaskNotification(
        'Download interrupted',
        '{displayName} — open Enjogerere Downloads to retry',
      ),
      canceled: const TaskNotification(
        'Download canceled',
        '{displayName}',
      ),
      progressBar: true, // Native transfer progress; saving remains a separate phase.
      tapOpensFile: false, // Never reveal unencrypted raw videos.
    );
    // Quarantine legacy crossed-series jobs before automatic native restart.
    // Keep the journal for diagnosis, but remove invalid native work so startup
    // cannot reschedule it. Valid jobs and other profiles remain untouched.
    for (final row in await _read(_jobsPreference)) {
      final job = PendingOfflineDownload.fromJson(row);
      try {
        job.validateIdentity();
        final record = await FileDownloader().database.recordForId(job.taskId);
        if (record != null) job.validateNativeUrl(record.task.url);
      } on StateError {
        await FileDownloader().cancelTaskWithId(job.taskId);
        FileDownloader().transfers.remove(job.taskId);
        await FileDownloader().database.deleteRecordWithId(job.taskId);
      }
    }
    await FileDownloader().start(autoCleanDatabase: false);
  }

  Future<bool> _sendSaveNotification(
    String method, [
    Map<String, String>? arguments,
  ]) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _saveNotificationChannel.invokeMethod<bool>(method, arguments)
          ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> _updateSaveNotification(PendingOfflineDownload job, String state, {int? progress}) =>
      _sendSaveNotification('update', {
        'taskId': job.taskId,
        'title': job.displayTitle,
        'state': state,
        if (progress != null) 'progress': progress.toString(),
      });

  Future<void> _finishSaveNotification(PendingOfflineDownload job, String state) async {
    // A network failure already owns a native error notification. Only post
    // a second-phase failure when local saving actually began.
    if (state == 'failed' && !_savingNotifications.contains(job.taskId)) return;
    _savingNotifications.remove(job.taskId);
    await _updateSaveNotification(job, job.owner == currentOwner ? state : 'dismiss');
  }

  Future<void> saveFailed(PendingOfflineDownload job) =>
      _finishSaveNotification(job, 'failed');

  Future<void> _serialize(Future<void> Function() operation) {
    final next = _writes.catchError((Object _) {}).then((_) => operation());
    _writes = next.catchError((Object _) {});
    return next;
  }

  Future<List<Map<String, dynamic>>> _read(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    return (jsonDecode(raw) as List)
        .map((entry) => Map<String, dynamic>.from(entry as Map))
        .toList();
  }

  Future<void> _upsert(String key, String entryKey, Map<String, dynamic> entry,
      String Function(Map<String, dynamic>) idOf) =>
      _serialize(() async {
        final rows = await _read(key);
        if (key == _jobsPreference) {
          for (final row in rows.where((row) => idOf(row) == entryKey)) {
            final old = PendingOfflineDownload.fromJson(row);
            final next = PendingOfflineDownload.fromJson(entry);
            if (old.kind == 'episode' && (old.content['id'] != next.content['id'] ||
                old.episode?['season_id'] != next.episode?['season_id'])) {
              throw StateError('Offline journal identity collision');
            }
          }
        }
        rows.removeWhere((row) => idOf(row) == entryKey);
        rows.add(entry);
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(key, jsonEncode(rows))) {
          throw StateError('Unable to persist offline download journal');
        }
      });

  Future<void> _remove(String key, String entryKey,
      String Function(Map<String, dynamic>) idOf) =>
      _serialize(() async {
        final rows = await _read(key);
        rows.removeWhere((row) => idOf(row) == entryKey);
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setString(key, jsonEncode(rows))) {
          throw StateError('Unable to update offline download journal');
        }
      });

  Future<void> remember(PendingOfflineDownload job) {
    job.validateIdentity();
    return _upsert(
        _jobsPreference,
        job.key,
        job.toJson(),
        (row) => PendingOfflineDownload.fromJson(row).key,
      );
  }

  Future<void> rememberSeason(PendingSeasonDownload plan) => _upsert(
        _seasonsPreference,
        plan.key,
        plan.toJson(),
        (row) => PendingSeasonDownload.fromJson(row).key,
      );

  Future<List<PendingOfflineDownload>> pendingForCurrentOwner() async {
    await _writes;
    return (await _read(_jobsPreference))
        .map(PendingOfflineDownload.fromJson)
        .where((job) => job.owner == currentOwner)
        .toList();
  }

  Future<List<PendingSeasonDownload>> pendingSeasonsForCurrentOwner() async {
    await _writes;
    return (await _read(_seasonsPreference))
        .map(PendingSeasonDownload.fromJson)
        .where((plan) => plan.owner == currentOwner)
        .toList();
  }

  /// Serializes local processing per media item. Native transfers may coexist.
  Future<void> runOnce(String key, Future<void> Function() work) async {
    if (!_running.add(key)) return;
    try {
      await work();
    } finally {
      _running.remove(key);
    }
  }

  DownloadTask _taskFor(PendingOfflineDownload job) => DownloadTask(
        taskId: job.taskId,
        url: job.url,
        filename: '${job.taskId}.download',
        displayName: job.displayTitle,
        allowPause: true,
        directory: 'enjogere_incoming',
        baseDirectory: BaseDirectory.applicationDocuments,
        group: transferGroup,
        transferHints: {TransferHint.largeFile},
      );

  /// Pre-enqueue every selected season episode while Dart is still running.
  /// WorkManager can then complete the whole batch if the app is terminated;
  /// local encryption/Hive finalization is recovered on the next app launch.
  Future<void> scheduleNative(PendingOfflineDownload job) async {
    job.validateIdentity();
    await initialize();
    if (job.owner != currentOwner || currentOwner.isEmpty) {
      throw StateError('Cannot schedule another profile\'s download');
    }
    final transfer = FileDownloader().transfers.forId(job.taskId);
    if (transfer == null) {
      await _enqueueVerified(job);
      return;
    }
    job.validateNativeUrl(transfer.task.url);
    // Never silently treat a failed/canceled native record as queued.
    if (_isTerminalFailure(transfer.status)) {
      await _restartTerminal(job);
    }
  }

  bool _isTerminalFailure(TaskStatus status) =>
      status == TaskStatus.failed ||
      status == TaskStatus.canceled ||
      status == TaskStatus.notFound;

  /// Delete only the old native task record; the durable account journal
  /// remains until encryption and Hive publishing succeed.
  Future<void> _restartTerminal(PendingOfflineDownload job) async {
    FileDownloader().transfers.remove(job.taskId);
    await FileDownloader().database.deleteRecordWithId(job.taskId);
    await _enqueueVerified(job);
  }

  Future<void> _enqueueVerified(PendingOfflineDownload job) async {
    if (!await FileDownloader().enqueue(_taskFor(job))) {
      throw StateError('Native download queue rejected the task');
    }
  }

  /// Retry a failed transfer while preserving its stable taskId and journal.
  /// A completed native transfer must be finalized through offline recovery,
  /// not downloaded twice. Active tasks are left running.
  Future<bool> retryFailed(PendingOfflineDownload job) async {
    job.validateIdentity();
    await initialize();
    if (job.owner != currentOwner) {
      throw StateError('Cannot retry a different profile\'s download');
    }
    final transfer = FileDownloader().transfers.forId(job.taskId);
    if (transfer == null) {
      await _enqueueVerified(job);
      return true;
    }
    job.validateNativeUrl(transfer.task.url);
    final status = transfer.status;
    if (status == TaskStatus.paused) {
      if (await transfer.resume()) return true;
      await _restartTerminal(job);
      return true;
    }
    if (status == TaskStatus.failed) {
      // A failed transfer can often resume using the server's strong ETag.
      // Avoid throwing away downloaded gigabytes just to retry.
      try {
        if (await transfer.resume()) return true;
      } catch (_) {
        // Only then fall back to a fresh durable task.
      }
    }
    if (_isTerminalFailure(status)) {
      await _restartTerminal(job);
      return true;
    }
    return false;
  }

  /// Reconnects to the SAME native task, including after process death.
  /// Incoming bytes are kept in app-private storage until encrypted + indexed.
  Future<File> copyCompletedTransfer(
    PendingOfflineDownload job,
    String destination,
    VideoDownloadProvider progress, {
    bool retryInterrupted = false,
  }) async {
    job.validateIdentity();
    await initialize();
    final existing = FileDownloader().transfers.forId(job.taskId);
    if (existing != null) job.validateNativeUrl(existing.task.url);
    if (retryInterrupted && existing != null && await retryFailed(job)) {
      await _updateSaveNotification(job, 'dismiss');
    }
    final transfer = await FileDownloader().transfers.getOrStart(_taskFor(job));
    job.validateNativeUrl(transfer.task.url);
    void updateProgress() {
      final current = transfer.progressNotifier.value;
      if (current != null && current.isFinite && current >= 0) {
        // Reserve 10% for local conversion, encryption and Hive publishing.
        progress.setDownloadProgress((current * 90).floor().clamp(0, 90).toInt(),
            job.mediaId);
      }
    }

    transfer.progressNotifier.addListener(updateProgress);
    updateProgress();
    try {
      final file = await transfer.file;
      if (!await file.exists() || await file.length() == 0) {
        throw StateError('Native download finished without a usable file');
      }
      if (job.owner == currentOwner && await _updateSaveNotification(job, 'saving', progress: 90)) {
        _savingNotifications.add(job.taskId);
      }
      final staging = File(destination);
      await staging.parent.create(recursive: true);
      await file.copy(destination);
      progress.setDownloadProgress(90, job.mediaId);
      return file;
    } finally {
      transfer.progressNotifier.removeListener(updateProgress);
    }
  }

  /// Call only after the encrypted file AND its Hive record are safely written.
  Future<void> complete(PendingOfflineDownload job, {
    File? incoming,
    // Test seam for the platform database; production always uses native cleanup.
    Future<void> Function(String taskId)? clearNativeRecord,
  }) async {
    try {
      await _remove(_jobsPreference, job.key,
          (row) => PendingOfflineDownload.fromJson(row).key);
    } catch (error) {
      debugPrint('Saved download journal cleanup deferred: ${error.runtimeType}');
    }
    try {
      if (incoming != null && await incoming.exists()) {
        await incoming.delete();
      }
      if (clearNativeRecord != null) {
        await clearNativeRecord(job.taskId);
      } else {
        FileDownloader().transfers.remove(job.taskId);
        await FileDownloader().database.deleteRecordWithId(job.taskId);
      }
    } catch (error) {
      debugPrint('Offline incoming-file cleanup deferred: ${error.runtimeType}');
    } finally {
      await _finishSaveNotification(job, 'dismiss');
      // Preserve the approved 100% confirmation without one completed notice
      // per episode. Android replaces this one account/profile-scoped notice.
      if (job.owner == currentOwner) {
        await _sendSaveNotification('update', {
          'taskId': 'completed${job.owner}',
          'title': job.displayTitle,
          'state': 'saved',
          'progress': '100',
        });
      }
    }
  }

  Future<void> completeSeason(PendingSeasonDownload plan) =>
      _remove(_seasonsPreference, plan.key,
          (row) => PendingSeasonDownload.fromJson(row).key);
}
