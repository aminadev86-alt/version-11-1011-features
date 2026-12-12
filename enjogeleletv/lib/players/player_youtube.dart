import 'dart:async';
import 'package:enjogerere/provider/playerprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class PlayerYoutube extends StatefulWidget {
  final int? videoId, videoType, typeId, otherId, stopTime, subvideoType;
  final String? playType, videoUrl, vUploadType, videoThumb;
  const PlayerYoutube(
      this.playType,
      this.videoId,
      this.videoType,
      this.typeId,
      this.otherId,
      this.videoUrl,
      this.stopTime,
      this.vUploadType,
      this.videoThumb,
      this.subvideoType,
      {super.key});

  @override
  State<PlayerYoutube> createState() => PlayerYoutubeState();
}

class PlayerYoutubeState extends State<PlayerYoutube> {
  YoutubePlayerController? controller;
  late PlayerProvider playerProvider;
  int? playerCPosition, videoDuration;
  StreamSubscription<YoutubeVideoState>? _subscription;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
    SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft]);
    playerProvider = Provider.of<PlayerProvider>(context, listen: false);
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    debugPrint("videoUrl :===> ${widget.videoUrl}");
    final String? videoId = YoutubePlayerController.convertUrlToId(widget.videoUrl ?? "");
    debugPrint("videoId :====> $videoId");

    final YoutubePlayerController newController = YoutubePlayerController.fromVideoId(
      videoId: videoId ?? '',
      autoPlay: true,
      params: const YoutubePlayerParams(
        showControls: true,
        mute: false,
        showFullscreenButton: true,
        loop: false,
      ),
    );

    _subscription?.cancel();
    _subscription = newController.videoStateStream.listen((state) {
      if (mounted) {
        playerCPosition = state.position.inMilliseconds;
        videoDuration = newController.metadata.duration.inMilliseconds;
      }
    });

    setState(() {
      controller = newController;
    });

    if (widget.playType == "Video" || widget.playType != "Show") {
      try {
        await playerProvider.addVideoView(
          widget.videoId.toString(),
          widget.videoType.toString(),
          widget.otherId.toString(),
        );
      } catch (e) {
        debugPrint("Error in addVideoView: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          onBackPressed();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Stack(
            children: [
              _buildPlayer(),
              if (!kIsWeb)
                Positioned(
                  top: 15,
                  left: 15,
                  child: SafeArea(
                    child: InkWell(
                      onTap: onBackPressed,
                      focusColor: gray.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.zero,
                      child: Utils.buildBackBtnDesign(context),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlayer() {
    if (controller == null) {
      return Utils.pageLoader();
    } else {
      return YoutubePlayerScaffold(
        backgroundColor: appBgColor,
        controller: controller!,
        autoFullScreen: true,
        defaultOrientations: const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
        lockedOrientations: const [
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ],
        builder: (context, player) {
          return Scaffold(
            body: Center(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return player;
                },
              ),
            ),
          );
        },
      );
    }
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _subscription?.cancel();
    controller?.close();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);
    super.dispose();
  }

  Future<bool> onBackPressed() async {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
        overlays: SystemUiOverlay.values);
    debugPrint("onBackPressed playerCPosition :===> $playerCPosition");
    debugPrint("onBackPressed videoDuration :===> $videoDuration");
    debugPrint("onBackPressed playType :===> ${widget.playType}");

    final String? playType = widget.playType;
    final String otherId = widget.otherId.toString();
    final String videoId = widget.videoId.toString();
    final String videoType = widget.videoType.toString();
    final String subvideoType = widget.subvideoType.toString();

    if (playType == "Video" || playType == "Show") {
      if ((playerCPosition ?? 0) > 0) {
        try {
          await playerProvider.addToContinue(
              otherId,
              videoId,
              videoType,
              subvideoType,
              "$playerCPosition");
        } catch (e) {
          debugPrint("Error in addToContinue: $e");
        }
        if (!mounted) return Future.value(false);
        Navigator.pop(context, true);
        return Future.value(true);
      } else {
        if (!mounted) return Future.value(false);
        Navigator.pop(context, false);
        return Future.value(true);
      }
    } else {
      if (!mounted) return Future.value(false);
      Navigator.pop(context, false);
      return Future.value(true);
    }
  }
}
