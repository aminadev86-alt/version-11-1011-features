import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'package:enjogerere/services/live_progress_sync.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/services/tv_startup_quality.dart';
import 'package:enjogerere/widget/tv_pause_details.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:uuid/uuid.dart';
import 'package:enjogerere/services/frontend_logs.dart';
import 'package:enjogerere/widget/tv_remote_slider.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:enjogerere/luna/player_gate.dart';
export 'package:enjogerere/luna/player_gate.dart' show PlayerVideo;
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:enjogerere_playback/enjogerere_playback.dart';

import 'dart:ui';

import 'package:chewie/chewie.dart';
import 'package:enjogerere/provider/playerprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:subtitle_wrapper_package/subtitle_wrapper_package.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../model/player_model.dart';

enum BottomItemType {
  episodes,
  aspectRatio,
  speed,
  subtitles,
  nextEpisode,
  audio,
  quality,
  brightness,
}

class PlayerVideoCore extends StatefulWidget {
  final PlayerModel playerModel;
  final QoeSink? onQoe;
  @visibleForTesting
  final PlaybackSession? playbackSession;
  final Future<PlaybackSource?> Function()? refreshSource;
  const PlayerVideoCore({
    required this.playerModel,
    this.onQoe,
    this.playbackSession,
    this.refreshSource,
    super.key,
  });

  @override
  State<PlayerVideoCore> createState() => _PlayerVideoState();
}

class _PlayerVideoState extends State<PlayerVideoCore>
    with WidgetsBindingObserver {
  late final PlayerConfig _config;
  late final PlaybackSession _engine;
  StreamSubscription<PlaybackSnapshot>? _engineSubscription;
  bool _switching = false;
  bool _retrying = false;
  final String _sessionRef = const Uuid().v4();
  String _attemptRef = const Uuid().v4();
  int _attempt = 0;
  String? _errorCode;
  bool _reportedProgress = false, _reportedBuffering = false, _awaitingRecovery = false;
  late final CoalescedSeek _seeker;

  void _report(String outcome, {String? code}) {
    unawaited(FrontendLogs.instance.record({
      'session_id': _sessionRef, 'action_id': _attemptRef,
      'attempt': _attempt.clamp(1, 8), 'engine': 'video_player',
      'outcome': outcome, 'content_id': widget.playerModel.playType == 'Show'
          ? widget.playerModel.otherId : widget.playerModel.videoId,
      'content_type': widget.playerModel.videoType,
      if (widget.playerModel.playType == 'Show') 'episode_id': widget.playerModel.videoId,
      if (code != null) 'error_code': code,
    }));
  }

  String _scaling = "fit";
  Timer? _captionTimer, _metricsTimer, _initialFocusTimer;
  bool _metricsBusy = false, _foreground = true, _disposing=false;
  bool get _ownsRemoteFocus => !_disposing && _playerFocusNode.hasFocus && ModalRoute.of(context)?.isCurrent!=false && !_showNextEpisodePopup;
  bool get _baseControlsFocused => _ownsRemoteFocus && !_isEpisodesDrawerOpen && !_isSpeedMenuOpen;
  List<Map> _usableTracks=[];

  Future<void> _captureMetrics() async {
    final driver = _engine.driver;
    if (_metricsBusy || !_foreground || !_engine.snapshot.progressObserved || driver is! VideoPlayerDriver || !mounted) return;
    _metricsBusy = true;
    final attempt = _attemptRef;
    try {
      final raw = await driver.native('metrics');
      final tracks=await driver.native('tracks');
      if(mounted&&_foreground&&attempt==_attemptRef&&tracks is List){final next=tracks.whereType<Map>().where((t)=>t['supported']==true).toList();
        if(next.toString()!=_usableTracks.toString())setState(()=>_usableTracks=next);}
      if (!mounted || !_foreground || attempt != _attemptRef || raw is! Map) return;
      final values = <String>[];
      for (final key in ['first_frame_ms', 'dropped_frames', 'buffered_ms', 'position_ms',
        'selected_video_bitrate', 'video_width', 'video_height',
        'frame_rate_milli', 'playback_speed_milli', 'api_level']) {
        final value = raw[key];
        if (value is int && value >= 0) values.add('$key=$value');
      }
      final decoder = raw['decoder'];
      if (decoder is String && RegExp(r'^[A-Za-z0-9_.-]{1,100}$').hasMatch(decoder)) values.add('decoder=$decoder');
      if (values.isNotEmpty) unawaited(FrontendLogs.instance.record({
        'session_id': _sessionRef, 'action_id': attempt, 'attempt': _attempt.clamp(1, 8),
        'engine': 'video_player', 'outcome': 'playbackProgress',
        'content_id': widget.playerModel.playType == 'Show' ? widget.playerModel.otherId : widget.playerModel.videoId,
        'content_type': widget.playerModel.videoType,
        if (widget.playerModel.playType == 'Show') 'episode_id': widget.playerModel.videoId,
        'error_code': 'NATIVE_METRICS', 'error_detail': values.join('; '),
      }));
    } catch (_) { /* Missing metrics never interrupt playback. */ }
    finally { _metricsBusy = false; }
  }

  bool _captionPollBusy = false;
  final ValueNotifier<String> _captions = ValueNotifier("");
  double _zoom = 1, _panX = 0, _panY = 0, _customAspect = 16 / 9;
  late PlayerProvider playerProvider;
  // Stored in milliseconds — used internally for resume/threshold logic
  int? playerCPosition, videoDuration;
  // Tracks whether we already saved progress (e.g. before next-episode nav)
  late final LiveProgressSync _liveProgress;
  ChewieController? _chewieController;
  VideoPlayerController? _videoPlayerController;
  String? _initError;
  bool _videoPlaying = false;
  bool _hasEverPlayed = false;
  bool _isBuffering = false;
  SubtitleController? subtitleController;
  late FocusNode _playerFocusNode;
  late FocusNode _retryFocusNode;
  Timer? _seekTimer;
  DateTime? _seekStartTime;
  Timer? _controlsHideTimer;
  final GlobalKey _chewieKey = GlobalKey();
  final ValueNotifier<bool> _showSeekBarNotifier = ValueNotifier(false);

  // --- TV Overlay and Focus State ---
  int _controlZone =
      1; // 0 = Top Bar, 1 = Seekbar/PlayPause, 2 = Bottom Toolbar
  int _topFocusedIndex = 0; // 0 = Back, 1 = Start Over
  int _bottomFocusedIndex = 0; // index into active bottom items
  bool _isEpisodesDrawerOpen = false;
  int _focusedEpisodeIndex = 0;
  bool _isSpeedMenuOpen = false;
  int _focusedSpeedIndex = 2; // default is 1.0x

  final List<double> _playbackSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];
  double _currentSpeed = 1.0;

  // Aspect ratio modes
  static const List<String> _aspectRatioModes = ['auto', 'original', 'fill', 'zoom'];
  String get _pictureModeLabel => switch (_scaling) {
    'auto' || 'fit' => 'Auto fit',
    'original' => 'Original',
    'fill' => 'Full screen',
    'zoom' => 'Zoom',
    _ => 'Picture fit',
  };

  late ScrollController _episodesScrollController;

  /* Next Episode Pop-up START */
  bool _seasonCompletionHandled = false;
  bool _showNextEpisodePopup = false;
  int _countdownSeconds = 5;
  Timer? _countdownTimer;
  static const int nextEpisodeThresholdMs = 60000; // 60 seconds
  static const int safeStartDelayMs = 3000;
  bool _hasShownNextEpisodePopup = false;
  int _initialPositionMs = 0;
  double _popupOpacity = 1.0;
  double _countdownProgress = 1.0; // 1.0 = full bar, 0.0 = empty
  late FocusNode _popupNextNode;
  late FocusNode _popupCancelNode;
  /* Next Episode Pop-up END */

  @override
  void initState() {
    _episodesScrollController = ScrollController();
    WidgetsBinding.instance.addObserver(this);
    _config = PlayerConfig.parse(widget.playerModel.playerConfig);
    _scaling = _config.string('scaling');
    _customAspect = _config.number('aspect_ratio');
    _zoom = _config.number('zoom');
    _panX = _config.number('pan_x');
    _panY = _config.number('pan_y');
    final progressUser = Constant.userID ?? '';
    final progressKids = Constant.userIsKid == true;
    final progressModel = widget.playerModel;
    final progressShow = progressModel.playType == 'Show';
    _liveProgress = LiveProgressSync(userId: progressUser, kids: progressKids,
      contentId: progressShow ? progressModel.otherId : progressModel.videoId,
      episodeId: progressShow ? progressModel.videoId : 0,
      videoType: progressModel.videoType, subVideoType: progressModel.subvideoType,
      seasonPosition: (progressModel.seasonNumber ?? 1) - 1,
      episodePosition: progressModel.currentEpiPos ?? 0,
      isCurrent: () => Constant.userID == progressUser && (Constant.userIsKid == true) == progressKids,
      send: (position, completed) async {
        final reply = await ApiService().addContinueWatching(
          progressShow ? progressModel.otherId : progressModel.videoId,
          progressShow ? progressModel.videoId : 0, progressModel.videoType,
          progressModel.subvideoType, position, progressUserId: progressUser,
          isKidsProfile: progressKids, completed: completed);
        return reply.status == 200 ? reply.progress : null;
      });
    _engine = widget.playbackSession ?? PlaybackSession(
      primary: VideoPlayerDriver.new,
      fallback: () => VideoPlayerDriver(softwareOnly: true),
      config: _config,
      saveOnDispose: false,
      onQoe: widget.onQoe,
      refreshSource: widget.refreshSource,
      onProgress: (position, duration) =>
          _savePeriodicProgress(position, duration),
    );
    _seeker = CoalescedSeek(_engine.seek);
    _engineSubscription = _engine.snapshots.listen(_syncEngine);
    unawaited(_restoreScaling());
    _startRuntimePolls();
    debugPrint("vUploadType ========> ${widget.playerModel.vUploadType}");
    // stopTime is in MILLISECONDS (consistent with phone app)
    _initialPositionMs = widget.playerModel.stopTime;
    // Progress is captured live; Back does not flush or create a save.
    playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    _playerFocusNode = FocusNode();
    _retryFocusNode = FocusNode();
    _popupNextNode = FocusNode();
    _popupCancelNode = FocusNode();
    WakelockPlus.enable();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if(!mounted||_disposing)return;
      _playerInit();
      _initialFocusTimer=Timer(const Duration(milliseconds: 100), () {
        if (mounted && !_disposing && _foreground && ModalRoute.of(context)?.isCurrent!=false && _initError == null && !_retrying) {
          _playerFocusNode.requestFocus();
          debugPrint("Player FocusNode focus requested");
        }
      });
    });
    super.initState();
  }

  void _startRuntimePolls(){
    _metricsTimer?.cancel();_captionTimer?.cancel();
    if(!_foreground||!mounted)return;
    _metricsTimer = Timer.periodic(const Duration(seconds: 30), (_) => unawaited(_captureMetrics()));
    _captionTimer = Timer.periodic(const Duration(milliseconds: 250), (
      _,
    ) async {
      final driver = _engine.driver;
      if (_captionPollBusy || driver is! VideoPlayerDriver || !mounted || !_foreground || !driver.status.initialized) return;
      _captionPollBusy = true;
      try {
        final text = await driver.native('captions');
        if (mounted && _foreground && identical(driver,_engine.driver) && text is String && _captions.value != text)
          _captions.value = text;
      } catch (_) {
      } finally {
        _captionPollBusy = false;
      }
    });
  }

  Future<void> _playerInit() async {
    if (!mounted) return;
    _stopSeeking();
    _attempt++;
    _attemptRef = const Uuid().v4();
    _reportedProgress = false;
    _awaitingRecovery = _attempt > 1;
    _reportedBuffering = false;
    _errorCode = null;
    _report('started');
    setState(() {
      _initError = null;
      _videoPlaying = false;
      _hasEverPlayed = false;
      _isBuffering = false;
    });

    /* Subtitles & Quality */
    if (!kIsWeb) {
      _loadSubtitle();
      if (widget.playerModel.playType == "Video" ||
          widget.playerModel.playType != "Show") {
        if (Constant.resolutionsUrls.isNotEmpty) {
          // Physical-display selection is performed once below after source discovery.
        }
      } else {
        Constant.resolutionsUrls.clear();
        Constant.resolutionsUrls = [];
      }
    }
    /* *********/

    var url = widget.playerModel.videoUrl;
    if (widget.playerModel.playType != 'Show' &&
        Constant.resolutionsUrls.isNotEmpty) {
      final screen = MediaQuery.of(context);
      final selected = tvStartupQuality(Constant.resolutionsUrls,
        displayHeight: screen.size.height * screen.devicePixelRatio,
        maxHeight: _config.heightCap);
      if (selected == null) {
        _setError('No available quality meets this device policy.');
        return;
      }
      url = selected.qualityUrl;
      playerProvider.setCurrentQuality(selected.qualityName);
    }
    try {
      final source = widget.playerModel.playType == 'Download'
          ? PlaybackSource(Uri.file(url), local: true)
          : PlaybackSource(Uri.parse(url));
      await _engine.load(
        source,
        position: Duration(milliseconds: widget.playerModel.stopTime),
        play: true,
      );
      if (!mounted || _engine.snapshot.state == PlaybackState.error) return;
      unawaited(
        playerProvider
            .addVideoView(
              widget.playerModel.videoId.toString(),
              widget.playerModel.videoType.toString(),
              widget.playerModel.otherId.toString(),
            )
            .catchError((Object _) {}),
      );
    } catch (_) {
      if (mounted) _setError('Unable to open this video. Please retry.');
    }
  }

  void _syncEngine(PlaybackSnapshot snapshot) {
    if (!mounted) return;
    final driver = _engine.driver;
    final controller = driver is VideoPlayerDriver ? driver.controller : null;
    if (controller != null &&
        controller.value.isInitialized &&
        !identical(controller, _videoPlayerController)) {
      _videoPlayerController?.removeListener(_videoPlayerListener);
      subtitleController?.detach();
      _chewieController?.dispose();
      _videoPlayerController = controller;
      _setupController();
    }
    final buffering = snapshot.state == PlaybackState.buffering ||
        snapshot.state == PlaybackState.preparing;
    if (snapshot.state == PlaybackState.error) {
      final code = snapshot.errorCode ?? 'PLAYBACK_FAILED';
      if (_errorCode != code || _initError == null) {
        _awaitingRecovery = true;
        _reportedProgress = false;
        _report(code.endsWith('TIMEOUT') ? 'timeout' : 'error', code: code);
        _setError(_messageFor(code), code: code);
      }
      return;
    }
    // Retain recovery controls during automatic preparation; dismiss only when ready.
    final recovered = _initError != null &&
        snapshot.state == PlaybackState.playing && snapshot.progressObserved;
    if (_isBuffering != buffering || recovered) {
      setState(() {
        _isBuffering = buffering;
        if (recovered) { _initError = null; _errorCode = null; }
      });
    }
    if (snapshot.state == PlaybackState.buffering && !_reportedBuffering) {
      _reportedBuffering = true;
      _report('buffering');
    } else if (snapshot.state == PlaybackState.playing) {
      _reportedBuffering = false;
      if (!_reportedProgress && snapshot.progressObserved) {
        _report(_awaitingRecovery ? 'recovered' : 'playbackProgress');
        _awaitingRecovery = false;
        _reportedProgress = true;
        unawaited(_captureMetrics());
      }
      if (recovered) WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _foreground && !_disposing && ModalRoute.of(context)?.isCurrent!=false && !_showNextEpisodePopup && _initError == null) _playerFocusNode.requestFocus();
      });
    }
  }

  String _messageFor(String code) {
    if (code.endsWith('TIMEOUT')) return 'Playback took too long. Retry or go back.';
    if (code == 'DECODER_FAILED') return 'This video could not be decoded. Retry or go back.';
    if (code == 'ACCESS_DENIED' || code == 'AUTH_REQUIRED') return 'Playback access was rejected. Go back and check your sign-in.';
    if (code == 'SOURCE_MISSING') return 'This video is unavailable. Retry or go back.';
    return 'Playback was interrupted. Retry or go back.';
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    unawaited(_engine.setForeground(state == AppLifecycleState.resumed));
    if (state == AppLifecycleState.resumed) _startRuntimePolls();
    if (state != AppLifecycleState.resumed) {
      _metricsTimer?.cancel();_captionTimer?.cancel();_initialFocusTimer?.cancel();_controlsHideTimer?.cancel();
      _stopSeeking();
      unawaited(_engine.pause());
      unawaited(_engine.saveProgress());
      _countdownTimer?.cancel();
    }
  }

  Future<void> _savePeriodicProgress(Duration position, Duration duration) async {
    if (widget.playerModel.playType != 'Video' && widget.playerModel.playType != 'Show') return;
    await _liveProgress.capture(position, duration);
  }

  String get _preferenceKey => 'playback_scaling_${Constant.userID ?? "guest"}';
  Future<void> _restoreScaling() async {
    if (_config.emergency) return;
    final stored = await SharedPre().read(_preferenceKey);
    final picture = PicturePreferences.restore(
      stored,
      PicturePreferences(
        mode: _scaling,
        zoom: _zoom,
        panX: _panX,
        panY: _panY,
        aspect: _customAspect,
      ),
      migrateLegacyOriginal: true,
    );
    if (mounted)
      setState(() {
        _scaling = _aspectRatioModes.contains(picture.mode) ? picture.mode : _config.string('scaling');
        // Geometry is supplied by validated server configuration, not old local sliders.
      });
  }

  Future<void> _loadSubtitle() async {
    if (_config.flag("subtitles_enabled") && Constant.subtitleUrls.isNotEmpty) {
      playerProvider.setCurrentSubtitle(Constant.subtitleUrls[0].subtitleLang);

      subtitleController = SubtitleController(
        subtitleUrl: Constant.subtitleUrls[0].subtitleUrl,
        subtitleType: SubtitleType.srt,
        showSubtitles: true,
      );
    }
  }

  void _videoPlayerListener() {
    if (!mounted) return;

    final int currentMs =
        (_chewieController?.videoPlayerController.value.position)
                ?.inMilliseconds ??
            0;
    final int durMs = (_chewieController?.videoPlayerController.value.duration)
            ?.inMilliseconds ??
        0;

    playerCPosition = currentMs;
    videoDuration = durMs;

    if (_videoPlayerController != null) {
      final value = _videoPlayerController!.value;
      if(_hasEverPlayed&&!value.isPlaying&&!value.isBuffering){_showSeekBarNotifier.value=true;_controlsHideTimer?.cancel();}
      if (value.hasError) return; // PlaybackSession owns bounded recovery.
      if (value.isBuffering != _isBuffering) {
        setState(() {
          _isBuffering = value.isBuffering;
        });
      }

      if (!_hasEverPlayed) {
        final bool isReadyToPlay = value.isInitialized &&
            !value.isBuffering &&
            value.isPlaying && (_engine.snapshot.progressObserved || value.position.inMilliseconds > _initialPositionMs + 100);
        if (isReadyToPlay) {
          setState(() {
            _hasEverPlayed = true;
            _videoPlaying = true;
          });
        }
      }
    }

    final episodes = widget.playerModel.episodeList;
    final position = widget.playerModel.currentEpiPos;
    final isFinalEpisode = episodes != null &&
        episodes.isNotEmpty &&
        position != null &&
        position == episodes.length - 1;
    if (widget.playerModel.enableSeasonBridge &&
        isFinalEpisode &&
        !_seasonCompletionHandled &&
        _hasEverPlayed &&
        (_videoPlayerController?.value.isCompleted ?? false)) {
      _seasonCompletionHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        if(!await onBackPressed(popContext:false)){if(mounted)setState(()=>_switching=false);return;}
        if (mounted)
          Navigator.pop(
            context,
            SeasonPlaybackCompleted(widget.playerModel.otherId),
          );
      });
    }

    /* Next Episode Countdown Logic */
    if (_config.flag("autoplay") &&
        widget.playerModel.playType == "Show" &&
        !_hasShownNextEpisodePopup &&
        !(widget.playerModel.enableSeasonBridge && isFinalEpisode)) {
      if (videoDuration != null && videoDuration! > 0) {
        final remainingMs = (videoDuration ?? 0) - (playerCPosition ?? 0);

        // Only trigger while the video is actually playing
        if (!(_chewieController?.videoPlayerController.value.isPlaying ??
            false)) {
          return;
        }

        // Check if we're within threshold of video end
        if (remainingMs <= nextEpisodeThresholdMs && remainingMs > 0) {
          if (_initialPositionMs >=
              ((videoDuration ?? 0) - nextEpisodeThresholdMs)) {
            if ((playerCPosition ?? 0) - _initialPositionMs <
                safeStartDelayMs) {
              return; // still within safe start delay
            }
          }

          // Auto-adjust countdown based on remaining seconds
          int remainingSec = (remainingMs / 1000).floor();
          _countdownSeconds = remainingSec < 5 ? remainingSec : 5;

          // Trigger popup
          if (!mounted) return;
          setState(() {
            _showNextEpisodePopup = true;
          });
          _hasShownNextEpisodePopup = true;

          _startCountdown();

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _showNextEpisodePopup) {
              _popupNextNode.requestFocus();
            }
          });
        }
      }
    }
    /* Next Episode Countdown Logic END */
  }

  Future<void> _setupController() async {
    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController!,
      autoPlay: false, // We call play() manually after seekTo — letting
      autoInitialize:
          false, // Chewie auto-play resets position to 0 on TV/ExoPlayer
      looping: false,
      fullScreenByDefault: false,
      allowFullScreen: false,
      hideControlsTimer: Duration.zero,
      showControls: false,
      placeholder: const SizedBox.shrink(),
      allowedScreenSleep: false,
      additionalOptions: (context) {
        return <OptionItem>[
          if (!kIsWeb && Constant.subtitleUrls.isNotEmpty)
            OptionItem(
              onTap: (c) {
                Navigator.pop(context);
                subtitleDialog();
              },
              iconData: Icons.subtitles,
              title: 'Subtitles',
            ),
          if (Constant.resolutionsUrls.isNotEmpty)
            OptionItem(
              onTap: (c) {
                Navigator.pop(context);
                qualityDialog();
              },
              iconData: Icons.video_collection_rounded,
              title: 'Quality',
            ),
        ];
      },
      cupertinoProgressColors: ChewieProgressColors(
        playedColor: colorPrimary,
        handleColor: complimentryColor,
        backgroundColor: grayDark,
        bufferedColor: whiteTransparent,
      ),
      materialProgressColors: ChewieProgressColors(
        playedColor: colorPrimary,
        handleColor: complimentryColor,
        backgroundColor: grayDark,
        bufferedColor: whiteTransparent,
      ),
      errorBuilder: (context, errorMessage) {
        return Center(
          child: MyText(
            color: white,
            text: errorMessage,
            textalign: TextAlign.center,
            fontsizeNormal: 14,
            fontweight: FontWeight.w600,
            fontsizeWeb: 16,
            multilanguage: false,
            maxline: 1,
            overflow: TextOverflow.ellipsis,
            fontstyle: FontStyle.normal,
          ),
        );
      },
    );
    _videoPlayerController!.addListener(_videoPlayerListener);
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  void _startSeekingForward() => _startSeeking(1);
  void _startSeekingBackward() => _startSeeking(-1);

  void _startSeeking(int direction) {
    if (!_config.visibleControls.contains('seek') || _seekTimer != null) return;
    _controlsHideTimer?.cancel();
    _seekStartTime = DateTime.now();
    void preview() {
      if (!mounted || _videoPlayerController == null) return;
      final elapsed = DateTime.now().difference(_seekStartTime!).inSeconds;
      final step = (_config.integer('seek_step_seconds') *
          (elapsed >= 6 ? 6 : elapsed >= 3 ? 3 : 1))
          .clamp(1, _config.integer('seek_max_seconds'));
      final value = _videoPlayerController!.value;
      _seeker.preview(Duration(seconds: direction * step), value.position, value.duration);
      setState(() {});
    }
    preview(); // A short tap must also move the target.
    _seekTimer = Timer.periodic(const Duration(milliseconds: 200), (_) => preview());
  }

  void _showControls() {
    if(!mounted||_disposing||!_foreground)return;
    _showSeekBarNotifier.value = true;
    _controlsHideTimer?.cancel();
    if (_seekTimer == null && !_isEpisodesDrawerOpen && !_isSpeedMenuOpen && (_videoPlayerController?.value.isPlaying ?? true)) {
      _controlsHideTimer = Timer(const Duration(seconds: 5), () {
        if(!mounted||!_foreground||_seekTimer!=null)return;
        setState(() {
          _showSeekBarNotifier.value = false;
          _controlZone = 1; // Play/Pause zone
          _topFocusedIndex = 0; // Default to Back
          _bottomFocusedIndex = 0; // Default to first item
        });
      });
    }
  }

  void _stopSeeking({bool commit = false}) {
    _seekTimer?.cancel();
    _seekTimer = null;
    _seekStartTime = null;
    if (commit) {
      if(mounted&&_foreground&&ModalRoute.of(context)?.isCurrent!=false)_showControls();
      unawaited(_seeker.commit().catchError((Object _) {
        if (mounted) _setError('Unable to seek. Please retry.', code: 'SEEK_FAILED');
      }));
    } else {
      _seeker.cancel();
    }
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownSeconds = _config.integer("next_episode_seconds");
    int totalSeconds = _countdownSeconds;

    _countdownProgress = 1.0; // full bar
    if (!mounted) return;
    setState(() {});

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      if (_countdownSeconds <= 1) {
        _countdownTimer?.cancel();
        _playNextEpisode();
      } else {
        _countdownSeconds--;
        _countdownProgress = _countdownSeconds / totalSeconds;
        setState(() {});
      }
    });
  }

  void _cancelNextEpisode() {
    if (!mounted) return;
    _countdownTimer?.cancel(); // Stop countdown timer
    setState(() {
      _showNextEpisodePopup = false; // Hide popup
    });
    _playerFocusNode
        .requestFocus(); // Return focus to the main player key listener!
    _hasShownNextEpisodePopup = true; // Prevent re-trigger during same playback
  }

  Future<void> _playNextEpisode() async {
    if (!mounted || _switching) return;
    final nextIndex=(widget.playerModel.currentEpiPos??0)+1;
    final epList=widget.playerModel.episodeList;
    if(epList==null||nextIndex<0||nextIndex>=epList.length)return;
    final nextEpisode=epList[nextIndex];
    _switching = true;
    setState(() {
      _popupOpacity = 0.0; // start fade-out
    });

    // Save (or clear) progress for the CURRENT episode before moving on
    if(!await onBackPressed(popContext:false)){if(mounted)setState(()=>_switching=false);return;}

    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    // Clear global caches so the next player loads episode-specific URLs
    Constant.resolutionsUrls.clear();
    Constant.subtitleUrls.clear();

    // Build new PlayerModel for next episode using typed fields
    final nextPlayerModel = PlayerModel(
      enableSeasonBridge: widget.playerModel.enableSeasonBridge,
      playType: widget.playerModel.playType,
      videoId: nextEpisode.id ?? 0,
      videoType: widget.playerModel.videoType,
      typeId: widget.playerModel.typeId,
      otherId: widget.playerModel.otherId,
      videoUrl: nextEpisode.video320 ?? nextEpisode.videoUrl ?? '',
      stopTime: nextEpisode.stopTime ?? 0, // resume from saved position if any
      vUploadType: nextEpisode.videoUploadType ?? '',
      videoThumb: tvFirstArtwork([widget.playerModel.videoThumb,nextEpisode.landscape]),
      subvideoType: widget.playerModel.subvideoType,
      currentEpiPos: nextIndex,
      episodeList: epList,
      videoTitle: widget.playerModel.videoTitle,description:widget.playerModel.description,titleLogo:widget.playerModel.titleLogo,contentPart:widget.playerModel.contentPart,
      episodeName: nextEpisode.name ?? '',
      seasonNumber: widget.playerModel.seasonNumber,
      episodeNumber: nextIndex + 1,
      releaseYear: widget.playerModel.releaseYear,
    );

    if (!mounted) return;

    setState(() {
      _showNextEpisodePopup = false;
    });

    await _engine.dispose();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PlayerVideo(playerModel: nextPlayerModel, onQoe: widget.onQoe),
      ),
    );
  }

  @override
  void dispose() {
    _disposing=true;
    WidgetsBinding.instance.removeObserver(this);
    _captionTimer?.cancel();
    _metricsTimer?.cancel();
    _initialFocusTimer?.cancel();
    _captions.dispose();
    unawaited(_engineSubscription?.cancel());
    WakelockPlus.disable();
    _report('userExit');
    _stopSeeking();
    _seeker.dispose();
    unawaited(const MethodChannel('enjogerere/device').invokeMethod('reset_window_brightness').catchError((Object _){}));
    _showSeekBarNotifier.dispose();
    _controlsHideTimer?.cancel();
    _countdownTimer?.cancel();
    _episodesScrollController.dispose();
    _playerFocusNode.dispose();
    _retryFocusNode.dispose();
    _popupNextNode.dispose();
    _popupCancelNode.dispose();

    if (_videoPlayerController != null) {
      _videoPlayerController!.removeListener(_videoPlayerListener);
    }

    if (_chewieController != null) {
      subtitleController?.detach();
      _chewieController!.dispose();
    }

    unawaited(_engine.dispose());

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );

    playerProvider.clearProvider();
    super.dispose();
  }

  Future<void> updateSubtitleUrl({required String subtitleUrl}) async {
    final uri = Uri.tryParse(subtitleUrl);
    if (uri == null || uri.scheme != 'https') return;
    final driver = _engine.driver;
    if (driver is! VideoPlayerDriver) return;
    final ext = uri.path.split('.').last.toLowerCase();
    if (!['srt', 'vtt', 'ass', 'ssa'].contains(ext)) return;
    try {
      await driver.native('external_subtitle', {
        'url': subtitleUrl,
        'format': ext,
      });
      subtitleController?.detach();
      subtitleController = null;
    } catch (_) {
      /* Missing native support is reported by the track menu. */
    }
  }

  Future<void> updateQualityUrl({
    required String qualityName,
    required String qualityUrl,
  }) async {
    if (_switching || playerProvider.currentQuality == qualityName) return;
    _switching = true;
    _stopSeeking();
    final position = _engine.snapshot.position;
    final playing = _engine.snapshot.state == PlaybackState.playing;
    try {
      final source = PlaybackSource(Uri.parse(qualityUrl));
      _videoPlayerController?.removeListener(_videoPlayerListener);
      _chewieController?.dispose();
      _chewieController = null;
      _videoPlayerController = null;
      setState(() {});
      await _engine.load(source, position: position, play: playing);
      if (mounted && _engine.snapshot.state != PlaybackState.error)
        playerProvider.setCurrentQuality(qualityName);
    } catch (_) {
      if (mounted) _setError('Unable to switch quality. Please retry.');
    } finally {
      _switching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          onBackPressed();
        }
      },
      child: Focus(
        focusNode: _playerFocusNode,
        onFocusChange:(focused){if(!focused&&_seekTimer!=null)_stopSeeking();if(mounted&&!_disposing)setState((){});},
        onKeyEvent: (node, event) {
          if (ModalRoute.of(context)?.isCurrent == false)
            return KeyEventResult.ignored;
          final key=event.logicalKey;
          final seekKey=key==LogicalKeyboardKey.arrowLeft||key==LogicalKeyboardKey.arrowRight||key==LogicalKeyboardKey.mediaFastForward||key==LogicalKeyboardKey.mediaRewind;
          if(event is KeyUpEvent){
            if(seekKey&&_seekTimer!=null){_stopSeeking(commit:true);return KeyEventResult.handled;}
            return KeyEventResult.ignored;
          }
          if(_leavingPlayer||_switching)return KeyEventResult.handled;
          if(event is KeyDownEvent&&!seekKey&&_seekTimer!=null)_stopSeeking(commit:true);
          if(event is KeyDownEvent&&isTvBack(key)){
            if(_isEpisodesDrawerOpen||_isSpeedMenuOpen){setState((){_isEpisodesDrawerOpen=false;_isSpeedMenuOpen=false;});_showControls();}
            else if(_showNextEpisodePopup){_countdownTimer?.cancel();setState(()=>_showNextEpisodePopup=false);_playerFocusNode.requestFocus();}
            else unawaited(onBackPressed());
            return KeyEventResult.handled;
          }
          if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
            return KeyEventResult.handled;

          if (_initError != null) {
            if (tvRemotePress(event) &&
                (event.logicalKey == LogicalKeyboardKey.goBack || event.logicalKey == LogicalKeyboardKey.escape)) {
              unawaited(onBackPressed());
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored; // Recovery children own D-pad/OK.
          }
          if(event is KeyDownEvent&&(key==LogicalKeyboardKey.mediaPlayPause||key==LogicalKeyboardKey.mediaPlay||key==LogicalKeyboardKey.mediaPause||key==LogicalKeyboardKey.mediaStop)){
            if(key==LogicalKeyboardKey.mediaPause||key==LogicalKeyboardKey.mediaStop||(key==LogicalKeyboardKey.mediaPlayPause&&_engine.snapshot.state==PlaybackState.playing))unawaited(_engine.pause());
            else unawaited(_engine.play());
            _showControls();return KeyEventResult.handled;
          }
          if (_chewieController == null) return KeyEventResult.ignored;
          if(event is KeyDownEvent&&(key==LogicalKeyboardKey.mediaFastForward||key==LogicalKeyboardKey.mediaRewind)){
            setState((){_controlZone=1;_isEpisodesDrawerOpen=false;_isSpeedMenuOpen=false;});_showControls();_startSeeking(key==LogicalKeyboardKey.mediaFastForward?1:-1);return KeyEventResult.handled;
          }
          if(event is KeyDownEvent&&key==LogicalKeyboardKey.mediaTrackNext){
            if(!_activeBottomItems.contains(BottomItemType.nextEpisode))return KeyEventResult.ignored;
            unawaited(_playNextEpisode());return KeyEventResult.handled;
          }
          if(event is KeyDownEvent&&key==LogicalKeyboardKey.mediaTrackPrevious){
            final index=widget.playerModel.currentEpiPos??0;
            if(index<=0||widget.playerModel.episodeList==null)return KeyEventResult.ignored;
            unawaited(_playEpisodeAtIndex(index-1));return KeyEventResult.handled;
          }
          if (_showNextEpisodePopup) return KeyEventResult.ignored;


          if (tvRemotePress(event)) {
            if (key == LogicalKeyboardKey.keyA &&
                _config.visibleControls.contains('scaling')) {
              _cycleAspectRatio();
              return KeyEventResult.handled;
            }
            if (key == LogicalKeyboardKey.mediaPlayPause ||
                key == LogicalKeyboardKey.mediaPlay ||
                key == LogicalKeyboardKey.mediaPause) {
              if (key == LogicalKeyboardKey.mediaPause ||
                  (key == LogicalKeyboardKey.mediaPlayPause &&
                      _engine.snapshot.state == PlaybackState.playing)) {
                unawaited(_engine.pause());
              } else {
                unawaited(_engine.play());
              }
              return KeyEventResult.handled;
            }
            if (key == LogicalKeyboardKey.goBack ||
                key == LogicalKeyboardKey.escape) {
              unawaited(onBackPressed());
              return KeyEventResult.handled;
            }
          }
          if(!tvRemotePress(event))return KeyEventResult.ignored;
          if(!isTvArrow(key)&&!isTvActivate(key))return KeyEventResult.ignored;
          final controlsWereHidden=!_showSeekBarNotifier.value;
          _showControls();

          // If controls are hidden, any key press (except system back / escape) shows them first
          if (controlsWereHidden) {
            if (key != LogicalKeyboardKey.goBack &&
                key != LogicalKeyboardKey.escape) {
              if (tvRemotePress(event)) {
                setState(() {
                  _showSeekBarNotifier.value = true;
                });
                _showControls();
              }
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          }

          if (tvRemotePress(event)) {
            // Handle Episodes Drawer D-pad navigation
            if (_isEpisodesDrawerOpen) {
              if (key == LogicalKeyboardKey.arrowDown) {
                setState(() {
                  final listLen = widget.playerModel.episodeList?.length ?? 0;
                  if (_focusedEpisodeIndex < listLen - 1) {
                    _focusedEpisodeIndex++;
                  }
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToFocusedEpisode();
                });
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowUp) {
                setState(() {
                  if (_focusedEpisodeIndex > 0) {
                    _focusedEpisodeIndex--;
                  }
                });
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  _scrollToFocusedEpisode();
                });
                return KeyEventResult.handled;
              }
              if (isTvActivate(key)) {
                _playEpisodeAtIndex(_focusedEpisodeIndex);
                setState(() {
                  _isEpisodesDrawerOpen = false;
                });
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowLeft ||
                  key == LogicalKeyboardKey.goBack ||
                  key == LogicalKeyboardKey.escape) {
                setState(() {
                  _isEpisodesDrawerOpen = false;
                });
                _showControls();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            }

            // Handle Speed Menu D-pad navigation
            if (_isSpeedMenuOpen) {
              if (key == LogicalKeyboardKey.arrowDown) {
                setState(() {
                  if (_focusedSpeedIndex < _playbackSpeeds.length - 1) {
                    _focusedSpeedIndex++;
                  }
                });
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowUp) {
                setState(() {
                  if (_focusedSpeedIndex > 0) {
                    _focusedSpeedIndex--;
                  }
                });
                return KeyEventResult.handled;
              }
              if (isTvActivate(key)) {
                final speed = _playbackSpeeds[_focusedSpeedIndex];
                _videoPlayerController!.setPlaybackSpeed(speed);
                setState(() {
                  _currentSpeed = speed;
                  _isSpeedMenuOpen = false;
                });
                _showControls();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowLeft ||
                  key == LogicalKeyboardKey.arrowRight ||
                  key == LogicalKeyboardKey.goBack ||
                  key == LogicalKeyboardKey.escape) {
                setState(() {
                  _isSpeedMenuOpen = false;
                });
                _showControls();
                return KeyEventResult.handled;
              }
              return KeyEventResult.ignored;
            }

            // Zone Selection (Up / Down)
            if (key == LogicalKeyboardKey.arrowUp) {
              setState(() {
                _movePlayerZone(-1);
              });
              return KeyEventResult.handled;
            }
            if (key == LogicalKeyboardKey.arrowDown) {
              setState(() {
                _movePlayerZone(1);
              });
              return KeyEventResult.handled;
            }

            // Zone specific horizontal navigation
            if (_controlZone == 0) {
              // Top Bar: 0 = Back, 1 = Start Over
              if (key == LogicalKeyboardKey.arrowLeft) {
                setState(() {
                  if (_topFocusedIndex > 0) _topFocusedIndex--;
                });
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowRight) {
                setState(() {
                  if (_topFocusedIndex < 1) _topFocusedIndex++;
                });
                return KeyEventResult.handled;
              }
            } else if (_controlZone == 1) {
              // Seekbar
              if (key == LogicalKeyboardKey.arrowLeft) {
                _startSeekingBackward();
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowRight) {
                _startSeekingForward();
                return KeyEventResult.handled;
              }
            } else if (_controlZone == 2) {
              // Bottom Toolbar
              final items = _activeBottomItems;
              if (key == LogicalKeyboardKey.arrowLeft) {
                setState(() {
                  if (_bottomFocusedIndex > 0) {
                    _bottomFocusedIndex--;
                  }
                });
                return KeyEventResult.handled;
              }
              if (key == LogicalKeyboardKey.arrowRight) {
                setState(() {
                  if (_bottomFocusedIndex < items.length - 1) {
                    _bottomFocusedIndex++;
                  }
                });
                return KeyEventResult.handled;
              }
            }

            // Action Selection (Select / Enter)
            if (isTvActivate(key)) {
              if (_controlZone == 0) {
                if (_topFocusedIndex == 0) {
                  onBackPressed();
                } else if (_topFocusedIndex == 1) {
                  _startOver();
                }
              } else if (_controlZone == 1) {
                // Play / Pause
                if (_chewieController!.videoPlayerController.value.isPlaying) {
                  _engine.pause();
                } else {
                  _engine.play();
                }
                setState(() {});
              } else if (_controlZone == 2) {
                final items = _activeBottomItems;
                if (_bottomFocusedIndex < items.length) {
                  final activeItem = items[_bottomFocusedIndex];
                  _triggerBottomItem(activeItem);
                }
              }
              return KeyEventResult.handled;
            }
          }


          return KeyEventResult.ignored;
        },
        child: Scaffold(
          backgroundColor: black,
          body: SafeArea(
            child: Stack(
              children: [
                // 1. The Video Player slot
                Center(child: _buildPage()),

                // 2. The Persistent Artwork Loading Overlay (fades out smoothly)
                if (_initError == null)
                  Positioned.fill(
                    child: AnimatedOpacity(
                      opacity: _videoPlaying ? 0.0 : 1.0,
                      duration: const Duration(milliseconds: 600),
                      curve: Curves.easeInOut,
                      child: IgnorePointer(
                        ignoring: _videoPlaying,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            const Positioned.fill(child:ColoredBox(color:Colors.black)),
                            if(widget.playerModel.videoThumb.trim().isNotEmpty)
                              Positioned.fill(child:Image(
                                image:tvImageProvider(widget.playerModel.videoThumb,width:1280,height:720,dpr:MediaQuery.devicePixelRatioOf(context)),
                                fit:BoxFit.cover,errorBuilder:(_,__,___)=>const SizedBox.shrink())),
                            Center(
                              child: SizedBox(
                                height: 70,
                                width: 70,
                                child: Utils.pageLoader(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // 2b. Buffering Overlay during seeks (only shown after first frame played)
                if (_initError == null && _hasEverPlayed && _isBuffering)
                  Center(
                    child: SizedBox(
                      height: 50,
                      width: 50,
                      child: Utils.pageLoader(),
                    ),
                  ),

                // 3. Custom Player Controls Overlay
                ValueListenableBuilder<bool>(
                  valueListenable: _showSeekBarNotifier,
                  builder: (context, showSeekBar, child) {
                    if (!showSeekBar || !_videoPlaying) {
                      return const SizedBox.shrink();
                    }
                    final controller=_videoPlayerController;
                    return Positioned.fill(child:controller==null?_buildOverlay():ValueListenableBuilder<VideoPlayerValue>(
                      valueListenable:controller,builder:(_,value,__)=>_buildOverlay()));
                  },
                ),
                if (_isEpisodesDrawerOpen && _videoPlaying)
                  _buildEpisodesDrawer(),
                if (_isSpeedMenuOpen && _videoPlaying) _buildSpeedMenu(),
                if (_showNextEpisodePopup &&
                    widget.playerModel.playType == "Show" &&
                    (widget.playerModel.episodeList?.isNotEmpty ?? false) &&
                    _videoPlaying)
                  Positioned(
                    bottom: 15,
                    right: 15,
                    child: _buildCountdownWidget(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _setError(String errorMsg, {String code = 'PREPARE_FAILED'}) {
    _stopSeeking();
    _controlsHideTimer?.cancel();
    _countdownTimer?.cancel();
    setState(() {
      _errorCode = code;
      _awaitingRecovery = true;
      _reportedProgress = false;
      _isBuffering = false;
      _showSeekBarNotifier.value = false;
      _isEpisodesDrawerOpen = false;
      _isSpeedMenuOpen = false;
      _showNextEpisodePopup = false;
      _initError = errorMsg;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _initError != null) {
        _retryFocusNode.requestFocus();
      }
    });
  }

  Future<void> _retryInit() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      await _playerInit();
      if (mounted && _foreground && !_disposing && ModalRoute.of(context)?.isCurrent!=false && !_showNextEpisodePopup && _initError == null) _playerFocusNode.requestFocus();
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Widget _buildPage() {
    if (_initError != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: colorPrimary, size: 60),
            const SizedBox(height: 16),
            Text(
              "Failed to load video",
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                _initError!,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: Colors.white60, fontSize: 12),
              ),
            ),
            const SizedBox(height: 12),
            Text('Code: ${_errorCode ?? "PLAYBACK_FAILED"}\nSupport reference: $_attemptRef',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ValueListenableBuilder<Map<String, ReportDelivery>>(
              valueListenable: FrontendLogs.instance.delivery,
              builder: (context, states, _) => Text(
                switch (states[_attemptRef]) {
                  ReportDelivery.received => 'Report received by support',
                  ReportDelivery.queued => 'Report queued for upload',
                  null => 'Report not sent — keep this reference',
                },
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ),
            const SizedBox(height: 24),
            Focus(
              key: const ValueKey('player-retry-focus'),
              focusNode: _retryFocusNode,
              autofocus: true,
              onKeyEvent: (node, event) {
                if (ModalRoute.of(context)?.isCurrent == false)
                  return KeyEventResult.ignored;
                if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
                  return KeyEventResult.handled;

                if (tvRemotePress(event) &&
                    (isTvActivate(event.logicalKey))) {
                  _retryInit();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: Builder(
                builder: (context) {
                  final isFocused = Focus.of(context).hasFocus;
                  return InkWell(
                    onTap: _retryInit,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isFocused
                            ? colorPrimary.withValues(alpha: 0.25)
                            : Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: isFocused
                              ? colorPrimary
                              : Colors.white.withValues(alpha: 0.15),
                          width: 1.5,
                        ),
                        boxShadow: isFocused
                            ? [
                                BoxShadow(
                                  color: colorPrimary.withValues(alpha: 0.35),
                                  blurRadius: 10,
                                ),
                              ]
                            : null,
                      ),
                      child: Text(
                        _retrying ? "Retrying…" : "Retry",
                        style: GoogleFonts.inter(
                          color: isFocused ? colorPrimary : Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            TextButton(onPressed: () => onBackPressed(), child: const Text('Back')),
          ],
        ),
      );
    }

    if (_chewieController != null &&
        _chewieController!.videoPlayerController.value.isInitialized) {
      if (kIsWeb) {
        return _buildPlayer();
      } else {
        if (subtitleController != null) {
          debugPrint("==================== With SUBTITLE ====================");
          return SubtitleWrapper(
            videoPlayerController: _chewieController!.videoPlayerController,
            subtitleController: subtitleController!,
            subtitleStyle: const SubtitleStyle(
              textColor: Colors.white,
              hasBorder: true,
            ),
            videoChild: _buildPlayer(),
          );
        } else {
          debugPrint("================== Without SUBTITLE ==================");
          return _buildPlayer();
        }
      }
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget _buildPlayer() {
    final controller = _videoPlayerController;
    if (controller == null || !controller.value.isInitialized)
      return const SizedBox.shrink();
    return Stack(
      fit: StackFit.expand,
      children: [
        ScaledVideo(
          source: controller.value.size,
          mode: _scaling,
          zoom: _zoom,
          panX: _panX,
          panY: _panY,
          customAspect: _customAspect,
          child: Stack(fit:StackFit.expand,children:[VideoPlayer(controller),if(_pictureBrightness<1)IgnorePointer(child:ColoredBox(color:Colors.black.withValues(alpha:1-_pictureBrightness)))]),
        ),
        Positioned(
          right: 48,
          bottom: 120,
          child: SkipMarkerControl(
            video: controller,
            engine: _engine,
            config: _config,
          ),
        ),
        Positioned(
          left: 48,
          right: 48,
          bottom: 54,
          child: IgnorePointer(
            child: ValueListenableBuilder<String>(
              valueListenable: _captions,
              builder: (context, text, _) => Text(
                text,
                textAlign: TextAlign.center,
                maxLines: 4,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  shadows: [
                    Shadow(
                      color: Colors.black,
                      blurRadius: 4,
                      offset: Offset(1, 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  String _getPlaybackTitle() {
    final title = widget.playerModel.videoTitle ?? "";
    final year = widget.playerModel.releaseYear ?? "";
    final yearStr = year.isNotEmpty ? " ($year)" : "";

    if (widget.playerModel.playType == "Show") {
      final seasonNum = widget.playerModel.seasonNumber ?? 1;
      final epNum = widget.playerModel.episodeNumber ?? 1;
      final epName = widget.playerModel.episodeName ?? "";

      final seasonStr = "S${seasonNum.toString().padLeft(2, '0')}";
      final epStr = "E${epNum.toString().padLeft(2, '0')}";

      return "$title$yearStr - $seasonStr$epStr - $epName";
    } else {
      return "$title$yearStr";
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    if (hours > 0) {
      return '${twoDigits(hours)}:${twoDigits(minutes)}:${twoDigits(seconds)}';
    } else {
      return '${twoDigits(minutes)}:${twoDigits(seconds)}';
    }
  }

  Widget _buildToolbarButton({
    required IconData icon,
    required String label,
    required bool isFocused,
  }) {
    return Semantics(button:true,label:label,focused:isFocused,child:TvFocusHighlight(focused:isFocused,child:SizedBox(width:84,height:56,
      child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[Icon(icon,color:isFocused?Colors.white:Colors.white60,size:25),
        if(isFocused)...[const SizedBox(height:5),Flexible(child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,style:GoogleFonts.inter(color:Colors.white,fontSize:11,height:1.1)))]]))));
  }

  Widget _buildTopButton({
    required IconData icon,
    required int index,
    required bool isFocused,
    required VoidCallback onTap,
  }) {
    return TvFocusHighlight(focused:isFocused,circular:true,child:Container(
      decoration: BoxDecoration(
        color: isFocused
            ? colorPrimary.withValues(alpha: 0.25)
            : Colors.white.withValues(alpha: 0.06),
        shape: BoxShape.circle,
        border: Border.all(
          color:
              isFocused ? colorPrimary : Colors.white.withValues(alpha: 0.15),
          width: 1.5,
        ),
        boxShadow: isFocused
            ? [
                BoxShadow(
                  color: colorPrimary.withValues(alpha: 0.35),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: ExcludeFocus(child:IconButton(
        icon: Icon(icon, color: isFocused ? colorPrimary : Colors.white),
        onPressed:(){setState((){_controlZone=0;_topFocusedIndex=index;});_playerFocusNode.requestFocus();onTap();},
      )),
    ));
  }

  void _scrollToFocusedEpisode() {
    if (!mounted || !_episodesScrollController.hasClients) return;

    // Height of each item including the vertical margins.
    const double itemHeight = 92.0;
    final double targetOffset = _focusedEpisodeIndex * itemHeight;

    // Viewport height (available height for the ListView)
    final double viewportHeight = MediaQuery.of(context).size.height - 120;

    // Center the item
    final double scrollTarget =
        targetOffset - (viewportHeight / 2) + (itemHeight / 2);

    final double maxScroll = _episodesScrollController.position.maxScrollExtent;
    final double clampedScroll = scrollTarget.clamp(0.0, maxScroll);

    _episodesScrollController.animateTo(
      clampedScroll,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
    );
  }

  Widget _buildEpisodesDrawer() {
    final episodes = widget.playerModel.episodeList ?? [];
    return Positioned(
      top: 0,
      bottom: 0,
      right: 0,
      child: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 350,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.75),
              border: Border(
                left: BorderSide(
                  color: Colors.white.withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.4),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Episodes",
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: ListView.builder(
                    controller: _episodesScrollController,
                    itemCount: episodes.length,
                    itemBuilder: (context, index) {
                      final ep = episodes[index];
                      final isFocused = _ownsRemoteFocus && _focusedEpisodeIndex == index;
                      final isPlaying =
                          widget.playerModel.currentEpiPos == index;
                      return TvFocusHighlight(focused:isFocused,radius:12,child:Container(
                        height: 80,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: isFocused
                              ? colorPrimary.withValues(alpha: 0.25)
                              : (isPlaying
                                  ? Colors.white.withValues(alpha: 0.1)
                                  : Colors.white.withValues(alpha: 0.03)),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isFocused
                                ? colorPrimary
                                : Colors.white.withValues(alpha: 0.1),
                            width: 1.5,
                          ),
                          boxShadow: isFocused
                              ? [
                                  BoxShadow(
                                    color: colorPrimary.withValues(alpha: 0.25),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: ExcludeFocus(child:ListTile(
                            leading: SizedBox(width:96,height:54,child:ClipRRect(borderRadius:BorderRadius.circular(8),child:Stack(fit:StackFit.expand,children:[
                              MyNetworkImage(imageUrl:ep.landscape ?? '',fit:BoxFit.cover,imgWidth:96,imgHeight:54),
                              Positioned(left:4,bottom:4,child:ColoredBox(color:const Color(0xcc08101b),child:Padding(
                                padding:const EdgeInsets.symmetric(horizontal:5,vertical:1),child:Text('${ep.episodeNumber ?? index+1}',
                                  key:ValueKey('tv-player-episode-number-$index'),style:GoogleFonts.inter(color:Colors.white,fontSize:14,fontWeight:FontWeight.w700))))),
                            ]))),
                            title: ep.description?.isNotEmpty==true?Text(ep.description!,maxLines:2,overflow:TextOverflow.ellipsis,
                              style:GoogleFonts.inter(color:Colors.white70,fontSize:12)):null,
                            trailing: isPlaying
                                ? const Icon(
                                    Icons.play_arrow,
                                    color: colorPrimary,
                                  )
                                : null,
                            onTap: () {
                              _focusedEpisodeIndex=index;_playerFocusNode.requestFocus();_playEpisodeAtIndex(index);
                            },
                          )),
                        ),
                      ));
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedMenu() {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () {
              setState(() {
                _isSpeedMenuOpen = false;
              });
            },
            child: Container(color: Colors.black54),
          ),
        ),
        Center(
          child: ClipRRect(
            borderRadius: BorderRadius.zero,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                width: 300,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.zero,
                  border: Border.all(
                    color: colorPrimary.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: colorPrimary.withValues(alpha: 0.15),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Playback Speed",
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Column(
                      children: List.generate(_playbackSpeeds.length, (index) {
                        final speed = _playbackSpeeds[index];
                        final isFocused = _ownsRemoteFocus && _focusedSpeedIndex == index;
                        final isCurrent = _currentSpeed == speed;
                        return TvFocusHighlight(focused:isFocused,child:Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: isFocused
                                ? colorPrimary.withValues(alpha: 0.25)
                                : Colors.transparent,
                            borderRadius: BorderRadius.zero,
                            border: Border.all(
                              color:
                                  isFocused ? colorPrimary : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: ExcludeFocus(child:ListTile(
                            title: Text(
                              "${speed}x",
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                color: isFocused ? colorPrimary : Colors.white,
                                fontWeight: isCurrent
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            onTap: () {
                              _focusedSpeedIndex=index;_playerFocusNode.requestFocus();_videoPlayerController!.setPlaybackSpeed(speed);
                              setState(() {
                                _currentSpeed = speed;
                                _isSpeedMenuOpen = false;
                              });
                            },
                          )),
                        ));
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<int> get _playerZones {
    final config=context.getInheritedWidgetOfExactType<TvPresentationScope>()?.notifier?.active;
    const ids={'title':0,'seekbar':1,'actions':2};
    return [for(final id in config?.order('player') ?? TvPresentation.slots['player']!)
      if((config?.visible('player.$id') ?? true)&&(id!='actions'||_activeBottomItems.isNotEmpty))ids[id]!];
  }
  void _movePlayerZone(int delta){
    final zones=_playerZones;if(zones.isEmpty)return;
    final index=zones.indexOf(_controlZone);
    _controlZone=zones[(index+delta).clamp(0,zones.length-1)];
  }

  List<BottomItemType> get _activeBottomItems {
    final List<BottomItemType> items = [];
    if (widget.playerModel.playType == "Show" &&
        (widget.playerModel.episodeList?.isNotEmpty ?? false)) {
      items.add(BottomItemType.episodes);
    }
    items.add(BottomItemType.aspectRatio);
    final backend=widget.playerModel.playerConfig ?? const <String,dynamic>{};
    final audio=backend['audio_tracks'];
    if(audio is List&&audio.length>1&&_usableTracks.where((t)=>t['type']==1).length>1)items.add(BottomItemType.audio);
    if(Constant.resolutionsUrls.length>1 || (backend['video_tracks'] is List && (backend['video_tracks'] as List).length>1&&_usableTracks.where((t)=>t['type']==2).length>1))items.add(BottomItemType.quality);
    items.add(BottomItemType.speed);
    items.add(BottomItemType.brightness);
    if(Constant.subtitleUrls.isNotEmpty || (backend['subtitle_tracks'] is List&&(backend['subtitle_tracks'] as List).isNotEmpty&&_usableTracks.any((t)=>t['type']==3)))items.add(BottomItemType.subtitles);
    if (widget.playerModel.playType == "Show" &&
        (widget.playerModel.episodeList?.isNotEmpty ?? false)) {
      items.add(BottomItemType.nextEpisode);
    }
    final names = {
      BottomItemType.episodes: 'episodes',
      BottomItemType.aspectRatio: 'scaling',
      BottomItemType.speed: 'speed',
      BottomItemType.brightness:'brightness',
      BottomItemType.subtitles: 'subtitles',
      BottomItemType.nextEpisode: 'episodes',
      BottomItemType.audio: 'audio',
      BottomItemType.quality: 'quality',
    };
    items.removeWhere((item) => !_config.visibleControls.contains(names[item]));
    items.sort(
      (a, b) => _config.visibleControls
          .indexOf(names[a]!)
          .compareTo(_config.visibleControls.indexOf(names[b]!)),
    );
    return items;
  }

  void _triggerBottomItem(BottomItemType item) {
    switch (item) {
      case BottomItemType.episodes:
        setState(() {
          _isEpisodesDrawerOpen = true;
          _focusedEpisodeIndex = widget.playerModel.currentEpiPos ?? 0;
        });
        _controlsHideTimer?.cancel();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToFocusedEpisode();
        });
        break;
      case BottomItemType.aspectRatio:
        _cycleAspectRatio();
        _showControls();
        break;
      case BottomItemType.brightness:
        _showBrightness();break;
      case BottomItemType.speed:
        setState(() {
          _isSpeedMenuOpen = true;
          _focusedSpeedIndex = _playbackSpeeds.indexOf(_currentSpeed);
          if (_focusedSpeedIndex == -1) _focusedSpeedIndex = 2;
        });
        _controlsHideTimer?.cancel();
        break;
      case BottomItemType.subtitles:
        _showNativeTracks(3);
        break;
      case BottomItemType.audio:
        _showNativeTracks(1);
        break;
      case BottomItemType.quality:
        _showNativeTracks(2);
        break;
      case BottomItemType.nextEpisode:
        _playNextEpisode();
        break;
    }
  }

  void _cycleAspectRatio() {
    if (_config.emergency) return;
    setState(
      () => _scaling = _aspectRatioModes[
          (_aspectRatioModes.indexOf(_scaling) + 1) % _aspectRatioModes.length],
    );
    unawaited(_savePicturePreferences());
  }

  double _pictureBrightness=1.0;
  Future<void> _showBrightness() async {
    if(!mounted)return;
    _controlsHideTimer?.cancel();
    await showDialog<void>(context:context,builder:(dialog)=>StatefulBuilder(builder:(context,change)=>TvDialogShell(
      title:const Text('Picture brightness'),children:[
        TvRemoteSlider(label:'Picture brightness',value:_pictureBrightness,min:0.25,max:1,divisions:15,autofocus:true,
          onChanged:(next){setState(()=>_pictureBrightness=next);change((){});}),
        TextButton(onPressed:()=>Navigator.pop(dialog),child:const Text('Done'))])));
    if(mounted)_showControls();
  }

  Future<void> _showNativeTracks(int type) async {
    final driver = _engine.driver;
    if (driver is! VideoPlayerDriver) return;
    List<dynamic> tracks = [];
    try {
      tracks = (await driver.native('tracks') as List? ?? [])
          .where((t) => t is Map && t['type'] == type && t['supported'] == true)
          .toList();
    } catch (_) {
      /* External tracks remain available below. */
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => TvDialogShell(
        title: Text(
          type == 1
              ? 'Audio tracks'
              : type == 2
                  ? 'Quality'
                  : 'Subtitles',
        ),
        children: [
          if (type == 2)
            ListTile(
              autofocus: true,
              title: const Text('Auto'),
              onTap: () async {
                try {
                  await driver.native('auto_quality');
                } catch (_) {}
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
            ),
          if (type == 3)
            ListTile(
              autofocus: true,
              title: const Text('Off'),
              onTap: () async {
                try {
                  await driver.native('disable_subtitles');
                } catch (_) {}
                subtitleController?.detach();
                subtitleController = null;
                _captions.value = '';
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
            ),
          if (tracks.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No selectable embedded tracks available.'),
            ),
          for (final t in tracks)
            ListTile(
              autofocus: type == 1 && t == tracks.first,
              selected: t['selected'] == true,
              title: Text(
                type == 2
                    ? '${t['height']}p'
                    : '${t['label'] == '' ? t['language'] : t['label']}',
              ),
              onTap: () async {
                try {
                  await driver.native('select_track', {
                    'group': t['group'],
                    'track': t['track'],
                  });
                } catch (_) {}
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
            ),
          if (type == 3 && Constant.subtitleUrls.isNotEmpty)
            ListTile(
              title: const Text('External subtitles'),
              onTap: () {
                Navigator.pop(dialogContext);
                subtitleDialog();
              },
            ),
          if (type == 2 && Constant.resolutionsUrls.isNotEmpty)
            ListTile(
              title: const Text('Other video sources'),
              onTap: () {
                Navigator.pop(dialogContext);
                qualityDialog();
              },
            ),
          ListTile(
            autofocus: true,
            title: const Text('Close'),
            onTap: () => Navigator.pop(dialogContext),
          ),
        ],
      ),
    );
  }

  Future<void> _savePicturePreferences() => SharedPre().save(
        _preferenceKey,
        PicturePreferences(
          mode: _scaling,
          zoom: _zoom,
          panX: _panX,
          panY: _panY,
          aspect: _customAspect,
        ).encode(),
      );

  Future<void> _playEpisodeAtIndex(int targetIndex) async {
    if (!mounted || _switching) return;
    final epList=widget.playerModel.episodeList;
    if(epList==null||targetIndex<0||targetIndex>=epList.length)return;
    final targetEpisode=epList[targetIndex];
    _switching = true;
    setState(() {
      _popupOpacity = 0.0;
    });

    if(!await onBackPressed(popContext:false)){if(mounted)setState(()=>_switching=false);return;}

    await Future.delayed(const Duration(milliseconds: 400));
    if (!mounted) return;

    Constant.resolutionsUrls.clear();
    Constant.subtitleUrls.clear();

    final nextPlayerModel = PlayerModel(
      enableSeasonBridge: widget.playerModel.enableSeasonBridge,
      playType: widget.playerModel.playType,
      videoId: targetEpisode.id ?? 0,
      videoType: widget.playerModel.videoType,
      typeId: widget.playerModel.typeId,
      otherId: widget.playerModel.otherId,
      videoUrl: targetEpisode.video320 ?? targetEpisode.videoUrl ?? '',
      stopTime: targetEpisode.stopTime ?? 0,
      vUploadType: targetEpisode.videoUploadType ?? '',
      videoThumb: tvFirstArtwork([widget.playerModel.videoThumb,targetEpisode.landscape]),
      subvideoType: widget.playerModel.subvideoType,
      currentEpiPos: targetIndex,
      episodeList: epList,
      videoTitle: widget.playerModel.videoTitle,description:widget.playerModel.description,titleLogo:widget.playerModel.titleLogo,contentPart:widget.playerModel.contentPart,
      episodeName: targetEpisode.name ?? '',
      seasonNumber: widget.playerModel.seasonNumber,
      episodeNumber: targetIndex + 1,
      releaseYear: widget.playerModel.releaseYear,
    );

    if (!mounted) return;

    setState(() {
      _showNextEpisodePopup = false;
      _isEpisodesDrawerOpen = false;
    });

    await _engine.dispose();
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) =>
            PlayerVideo(playerModel: nextPlayerModel, onQoe: widget.onQoe),
      ),
    );
  }

  void _startOver() async {
    if (_chewieController != null) {
      await _engine.seek(Duration.zero);
      await _engine.play();
      _showControls();
      setState(() {});
    }
  }

  Widget _buildOverlay() {
    final position = _seeker.visualTarget ?? _chewieController?.videoPlayerController.value.position ??
        Duration.zero;
    final duration = _chewieController?.videoPlayerController.value.duration ??
        Duration.zero;
    final isPlaying =
        _chewieController?.videoPlayerController.value.isPlaying ?? false;

    final paused = !isPlaying;
    final bottomItems = _activeBottomItems;

    final zones=_playerZones;
    if(zones.isNotEmpty&&!zones.contains(_controlZone))_controlZone=zones.first;
    return Container(
      decoration:BoxDecoration(gradient:LinearGradient(begin:paused?Alignment.centerLeft:Alignment.topCenter,end:paused?Alignment.centerRight:Alignment.bottomCenter,
        colors:paused?const [Color(0xe6000000),Color(0x99000000),Color(0x33000000),Color(0x22000000)]:const [Color(0xcc000000),Colors.transparent,Colors.transparent,Color(0xdd000000)],stops:const [0,.35,.70,1])),
      padding:EdgeInsets.fromLTRB(28,16,28,8),
      child:DecoratedBox(decoration:const BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Colors.transparent,Colors.transparent,Color(0xb8000000)],stops:[0,.55,1])),child:TvConfiguredSections(page:'player',sections:{
        'title':Expanded(child:Stack(children:[Align(alignment:Alignment.topCenter,child:Row(children:[
          _buildTopButton(icon:Icons.arrow_back,index:0,isFocused:_baseControlsFocused&&_controlZone==0&&_topFocusedIndex==0,onTap:onBackPressed),
          const Spacer(),
          _buildTopButton(icon:Icons.replay,index:1,isFocused:_baseControlsFocused&&_controlZone==0&&_topFocusedIndex==1,onTap:_startOver),
        ])),if(paused)Align(alignment:Alignment.centerLeft,child:SizedBox(width:MediaQuery.sizeOf(context).width*.54,
          child:TvPauseDetails(key:const ValueKey('tv-paused-details'),poster:widget.playerModel.videoThumb,title:widget.playerModel.videoTitle ?? _getPlaybackTitle(),
            logo:widget.playerModel.titleLogo,contentPart:widget.playerModel.contentPart,description:widget.playerModel.description ?? '',metadata:[
              if(widget.playerModel.releaseYear?.isNotEmpty==true)widget.playerModel.releaseYear!,
              if(widget.playerModel.episodeName?.isNotEmpty==true)widget.playerModel.episodeName!,
            ].join(' · '))))])),
        'seekbar': Row(
                children: [
                  TvFocusHighlight(focused:_baseControlsFocused&&_controlZone==1,circular:true,child:Container(
                    decoration: BoxDecoration(
                      color: (_baseControlsFocused && _controlZone == 1)
                          ? colorPrimary.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: (_baseControlsFocused && _controlZone == 1)
                            ? colorPrimary
                            : Colors.white.withValues(alpha: 0.15),
                        width: 1.5,
                      ),
                    ),
                    child: ExcludeFocus(child:IconButton(
                      icon: Icon(
                        isPlaying ? Icons.pause : Icons.play_arrow,
                        color:
                            (_baseControlsFocused && _controlZone == 1) ? colorPrimary : Colors.white,
                      ),
                      onPressed: () {
                        _controlZone=1;_playerFocusNode.requestFocus();
                        if (isPlaying) {
                          _engine.pause();
                        } else {
                          _engine.play();
                        }
                        setState(() {});
                      },
                    )),
                  )),
                  const SizedBox(width: 16),
                  Text(
                    _formatDuration(position),
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child:ExcludeFocus(child:SliderTheme(data:SliderTheme.of(context).copyWith(trackHeight:3,activeTrackColor:colorPrimary,thumbColor:colorPrimary,inactiveTrackColor:Colors.white38,
                      thumbShape:const RoundSliderThumbShape(enabledThumbRadius:6)),child:Slider(
                      value:position.inMilliseconds.toDouble().clamp(0.0,duration.inMilliseconds>0?duration.inMilliseconds.toDouble():1.0),
                      min:0,max:duration.inMilliseconds>0?duration.inMilliseconds.toDouble():1.0,
                      onChanged:!_config.visibleControls.contains('seek')||duration==Duration.zero?null:(value){
                        _controlsHideTimer?.cancel();
                        _seeker.previewTo(Duration(milliseconds:value.round()),duration);setState((){});},
                      onChangeEnd:(_){unawaited(_seeker.commit().catchError((Object _){}));_showControls();},
                    ))),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    _formatDuration(duration),
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
        'actions':Padding(padding:const EdgeInsets.only(top:4),child:SizedBox(width:double.infinity,height:62,
          child:FittedBox(fit:BoxFit.scaleDown,child:Row(mainAxisAlignment:MainAxisAlignment.center,
                children: List.generate(bottomItems.length, (index) {
                  final item = bottomItems[index];
                  final isFocused =
                      _controlZone == 2 && _bottomFocusedIndex == index;

                  IconData icon;
                  String label;
                  switch (item) {
                    case BottomItemType.episodes:
                      icon = Icons.video_library;
                      label = "Episodes";
                      break;
                    case BottomItemType.aspectRatio:
                      icon = Icons.aspect_ratio;
                      label = 'Fit';
                      break;
                    case BottomItemType.brightness:
                      icon=Icons.brightness_6_outlined;label='Brightness';break;
                    case BottomItemType.speed:
                      icon = Icons.speed;
                      label = "Speed";
                      break;
                    case BottomItemType.subtitles:
                      icon = Icons.subtitles;
                      label = "Subtitles";
                      break;
                    case BottomItemType.audio:
                      icon = Icons.audiotrack;
                      label = 'Audio';
                      break;
                    case BottomItemType.quality:
                      icon = Icons.high_quality;
                      label = 'Quality';
                      break;
                    case BottomItemType.nextEpisode:
                      icon = Icons.skip_next;
                      label = "Next Episode";
                      break;
                  }

                  return ExcludeFocus(child:InkWell(
                    onTap: () {
                      setState((){_controlZone=2;_bottomFocusedIndex=index;});_playerFocusNode.requestFocus();_triggerBottomItem(item);
                    },
                    child: _buildToolbarButton(
                      icon: icon,
                      label: label,
                      isFocused: isFocused,
                    ),
                  ));
                }),
              )))),
      })),
    );
  }

  Future<void> subtitleDialog() async {
    final subtitles=List.of(Constant.subtitleUrls);
    final option =
        await showTvChoices<int>(context, title: 'Subtitles', options: [
      const TvChoice('Off', -1),
      for (int i = 0; i < subtitles.length; i++)
        TvChoice(subtitles[i].subtitleLang, i,
            selected: playerProvider.currentSubtitle ==
                subtitles[i].subtitleLang),
    ]);
    if (!mounted || option == null) return;
    if (option == -1) {
      subtitleController?.detach();
      subtitleController = null;
      _captions.value = '';
    } else {
      if(option<0||option>=subtitles.length)return;
      final track = subtitles[option];
      playerProvider.setCurrentSubtitle(track.subtitleLang);
      updateSubtitleUrl(subtitleUrl: track.subtitleUrl);
    }
    if (mounted) _playerFocusNode.requestFocus();
  }

  Future<void> qualityDialog() async {
    final qualities=List.of(Constant.resolutionsUrls);
    final option =
        await showTvChoices<int>(context, title: 'Video quality', options: [
      for (int i = 0; i < qualities.length; i++)
        TvChoice(qualities[i].qualityName, i,
            selected: playerProvider.currentQuality ==
                qualities[i].qualityName),
    ]);
    if (!mounted || option == null) return;
    if(option<0||option>=qualities.length)return;
    final source = qualities[option];
    await updateQualityUrl(
        qualityName: source.qualityName, qualityUrl: source.qualityUrl);
    if (mounted) _playerFocusNode.requestFocus();
  }

  /// Navigation only. Live progress is independent of Back.
  bool _leavingPlayer=false;
  Future<bool> onBackPressed({bool popContext = true}) async {
    if(!mounted||_leavingPlayer)return false;
    _stopSeeking();
    if (popContext && _initError==null && _chewieController!=null && _showSeekBarNotifier.value) {
      _controlsHideTimer?.cancel();
      setState(() {
        _showSeekBarNotifier.value = false;
        _isEpisodesDrawerOpen = false;
        _isSpeedMenuOpen = false;
      });
      return false;
    }
    _leavingPlayer=true;
    try{await _engine.dispose();}catch(_){_leavingPlayer=false;return false;}
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );

    if (popContext && mounted) {
      Navigator.pop(
        context,
        widget.playerModel.playType == "Video" ||
            widget.playerModel.playType == "Show",
      );
    }
    return Future.value(true);
  }

  Widget _buildCountdownWidget() {
    final nextIndex = (widget.playerModel.currentEpiPos ?? 0) + 1;
    final epList = widget.playerModel.episodeList;
    String nextEpName = "";
    if (epList != null && nextIndex < epList.length) {
      nextEpName = epList[nextIndex].name ?? "";
    }

    final bool isPopupFocused =
        _popupNextNode.hasFocus || _popupCancelNode.hasFocus;

    return AnimatedOpacity(
      opacity: _popupOpacity,
      duration: const Duration(milliseconds: 400),
      child: ClipRRect(
        borderRadius: BorderRadius.zero,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: (MediaQuery.of(context).size.width * 0.45),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.85),
              borderRadius: BorderRadius.zero,
              border: Border.all(
                color: isPopupFocused
                    ? colorPrimary.withOpacity(0.5)
                    : Colors.white.withOpacity(0.12),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isPopupFocused
                      ? colorPrimary.withOpacity(0.2)
                      : Colors.black.withOpacity(0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MyText(
                        color: white,
                        multilanguage: false,
                        text: "Next Episode",
                        textalign: TextAlign.start,
                        fontsizeNormal: 14,
                        fontweight: FontWeight.w700,
                        fontsizeWeb: 16,
                        maxline: 1,
                        overflow: TextOverflow.ellipsis,
                        fontstyle: FontStyle.normal,
                      ),
                      if (nextEpName.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        MyText(
                          color: colorPrimary,
                          multilanguage: false,
                          text: nextEpName,
                          textalign: TextAlign.start,
                          fontsizeNormal: 11,
                          fontweight: FontWeight.w600,
                          fontsizeWeb: 13,
                          maxline: 1,
                          overflow: TextOverflow.ellipsis,
                          fontstyle: FontStyle.normal,
                        ),
                      ],
                      const SizedBox(height: 6),
                      MyText(
                        color: Colors.white70,
                        multilanguage: false,
                        text: "Playing in $_countdownSeconds sec",
                        textalign: TextAlign.start,
                        fontsizeNormal: 11,
                        fontweight: FontWeight.normal,
                        fontsizeWeb: 13,
                        maxline: 1,
                        overflow: TextOverflow.ellipsis,
                        fontstyle: FontStyle.normal,
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 4,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.zero,
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.linear,
                            width: (MediaQuery.of(context).size.width * 0.3) *
                                _countdownProgress,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [colorPrimary, Colors.blueAccent],
                              ),
                              borderRadius: BorderRadius.zero,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                FocusBase(
                  focusNode: _popupNextNode,
                  shape: 1,
                  onPressed: _playNextEpisode,
                  child: Container(
                    height: 44,
                    width: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _popupNextNode.hasFocus
                          ? colorPrimary
                          : Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow,
                      color:
                          _popupNextNode.hasFocus ? Colors.black : colorPrimary,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FocusBase(
                  focusNode: _popupCancelNode,
                  shape: 1,
                  onPressed: _cancelNextEpisode,
                  child: Container(
                    height: 44,
                    width: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _popupCancelNode.hasFocus
                          ? Colors.white
                          : Colors.white.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close,
                      color: _popupCancelNode.hasFocus
                          ? Colors.black
                          : Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
