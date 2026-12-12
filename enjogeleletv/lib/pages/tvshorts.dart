import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'dart:async';
import 'dart:developer';

import 'package:chewie/chewie.dart';
import 'package:enjogerere/model/contentdetailmodel.dart';

import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/shortsprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';

import 'package:enjogerere/shimmer/shimmerwidget.dart';

import 'package:enjogerere/provider/videobyidprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/utils.dart';

import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/mytext.dart';

import 'package:expandable_text/expandable_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:provider/provider.dart';

import 'package:sidebarx/sidebarx.dart';
import 'package:video_player/video_player.dart';

class TVShorts extends StatefulWidget {
  final int videoId, subVideoType, videoType, typeId;
  const TVShorts(
    this.videoId,
    this.subVideoType,
    this.videoType,
    this.typeId, {
    super.key,
    required SidebarXController controller,
  }) : _controller = controller;

  final SidebarXController _controller;

  @override
  State<TVShorts> createState() => TVShortsState();
}

class TVShortsState extends State<TVShorts> {
  late VideoByIDProvider videoByIDProvider;
  late HomeProvider homeProvider;
  late ShowDetailsProvider showDetailsProvider;
  late ShortsProvider shortsprovider;

  int preSidebarExpanded = 0;
  bool gridFocusNodes = false;
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;

  int? playerCPosition, videoDuration;
  int _currentEpisodeIndex = -1;
  final ScrollController _episodeScrollController = ScrollController();

  @override
  void initState() {
    videoByIDProvider = Provider.of<VideoByIDProvider>(context, listen: false);
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    showDetailsProvider =
        Provider.of<ShowDetailsProvider>(context, listen: false);
    shortsprovider = Provider.of<ShortsProvider>(context, listen: false);

    super.initState();
    _getData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      preSidebarExpanded = homeProvider.isSidebarExpanded;
      homeProvider.setSidebarExpanded(4);
      // _setupController();
    });
  }

  Future<void> _getData() async {
    Utils.getCurrencySymbol();
    await showDetailsProvider.getSectionDetails(
        widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    await getAllEpisode(
        0, showDetailsProvider.contentDetailModel.result?[0].season);
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  Future<void> openDetailPage(int dataPos, String pageName, int videoId,
      int upcomingType, int videoType, int typeId) async {
    debugPrint("pageName123 ==========> $pageName");
    debugPrint("videoId123 ==========> $videoId");
    debugPrint("videoType123 ==========> $videoType");
    debugPrint("typeId123 ==========> $typeId");
    if (!mounted) return;
    Utils.openDetails(
      context: context,
      controller: widget._controller,
      videoId: videoId,
      subVideoType: upcomingType,
      videoType: videoType,
      typeId: typeId,
    );
  }

  Future<void> getAllEpisode(int position, List<Season>? seasonList) async {
    log("position ====> $position");
    log("seasonList seasonID ====> ${seasonList?[position].id}");
    await shortsprovider.getEpisodeByShortsId(
        seasonList?[position].id ?? 0, widget.videoId);
    if (shortsprovider.episodeBySeasonModel.status == 200) {
      if (shortsprovider.episodeBySeasonModel.result != null) {
        debugPrint(
            "mCurrentEpiPos ====> ${showDetailsProvider.mCurrentEpiPos}");
        if (showDetailsProvider.mCurrentEpiPos == -1) {
          return;
        }
      }
    }
  }

  Future<void> _disposePlayer() async {
    if (_videoPlayerController != null) {
      _videoPlayerController!.removeListener(_videoListener);
      await _videoPlayerController!.dispose();
      _videoPlayerController = null;
    }

    if (_chewieController != null) {
      _chewieController!.dispose();
      _chewieController = null;
    }
  }

  void _videoListener() {
    final controller = _videoPlayerController;
    final position = controller?.value.position;
    final duration = controller?.value.duration;

    if (duration!.inMilliseconds > 0 &&
        position! >= duration &&
        !controller!.value.isPlaying) {
      _onVideoCompleted();
    }
  }

  void _onVideoCompleted() {
    final provider = context.read<ShortsProvider>();

    final totalEpisodes = provider.episodeBySeasonModel.result?.length ?? 0;

    if (provider.selectedEpisode < totalEpisodes - 1) {
      provider.setSelectedEpisode(provider.selectedEpisode + 1);
    } else {
      debugPrint("Last episode completed");
    }
  }

  Future<void> _initializePlayer(String url) async {
    await _disposePlayer();

    _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(url));

    await _videoPlayerController!.initialize();

    _videoPlayerController!.addListener(_videoListener);

    _chewieController = ChewieController(
      videoPlayerController: _videoPlayerController!,
      autoPlay: true,
      looping: false,
      showControls: true,
      allowFullScreen: false,
      hideControlsTimer: const Duration(seconds: 1),
      deviceOrientationsOnEnterFullScreen: [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
      deviceOrientationsAfterFullScreen: [
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ],
      errorBuilder: (context, errorMessage) {
        return Center(
          child: MyText(
            text: errorMessage,
            color: Colors.white,
          ),
        );
      },
    );

    if (mounted) setState(() {});
  }

  void _scrollToFocusedEpisode(int index) {
    if (!_episodeScrollController.hasClients) return;

    const int columns = 4;
    const double itemHeight = 200; // adjust if needed
    const double spacing = 10;

    final row = index ~/ columns;
    final targetOffset = row * (itemHeight + spacing);

    _episodeScrollController.animateTo(
      targetOffset.clamp(
        0,
        _episodeScrollController.position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _focusVideo(ShortsProvider p) {
    p.setIsVideoFocuse(true);
    p.setIsSeasonFocuse(false);
  }

  void _focusSeason(ShortsProvider p) {
    p.setIsVideoFocuse(false);
    p.setIsSeasonFocuse(true);
  }

  void _focusGrid(ShortsProvider p) {
    p.setIsVideoFocuse(false);
    p.setIsSeasonFocuse(false);
  }

  @override
  void dispose() {
    _disposePlayer();
    shortsprovider.cleanLoaddedData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeProvider.setSidebarExpanded(preSidebarExpanded);
    });

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBgColor,
      body: SafeArea(
        child: Focus(
          autofocus: true,
          onKeyEvent: (node, event) {
            if (ModalRoute.of(context)?.isCurrent == false)
              return KeyEventResult.ignored;
            if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey))
              return KeyEventResult.handled;

            if (!tvRemotePress(event)) return KeyEventResult.handled;
            final shortsProvider = context.read<ShortsProvider>();
            final showDetailsProvider = context.read<ShowDetailsProvider>();
            if (shortsProvider.isVideoFocuse) {
              if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                shortsProvider.setVideoFocuseIndex(0);
                return KeyEventResult.handled;
              }

              if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                shortsProvider.setVideoFocuseIndex(1);
                return KeyEventResult.handled;
              }
              if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                final data = shortsprovider.episodeBySeasonModel
                    .result?[shortsprovider.selectedEpisode];
                if (data?.isPremium == 1 && data?.isBuy != 1) {
                  shortsProvider.setVideoFocuseIndex(2);
                }
                return KeyEventResult.handled;
              }

              if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                if (shortsprovider.videoFocuseIndex == 2) {
                  shortsProvider.setVideoFocuseIndex(0);
                } else {
                  _focusSeason(shortsProvider);
                }

                return KeyEventResult.handled;
              }

              if (event.logicalKey == LogicalKeyboardKey.select ||
                  event.logicalKey == LogicalKeyboardKey.enter) {
                final totalEpisodes =
                    shortsProvider.episodeBySeasonModel.result?.length ?? 0;

                if (shortsProvider.videoFocuseIndex == 0 &&
                    shortsProvider.selectedEpisode > 0) {
                  shortsProvider
                      .setSelectedEpisode(shortsProvider.selectedEpisode - 1);
                } else if (shortsProvider.videoFocuseIndex == 1 &&
                    shortsProvider.selectedEpisode < totalEpisodes - 1) {
                  shortsProvider
                      .setSelectedEpisode(shortsProvider.selectedEpisode + 1);
                } else if (shortsProvider.videoFocuseIndex == 2) {
                  dynamic isSubscribed = Utils.openSubscription(
                    context: context,
                    controller: widget._controller,
                  );
                  if (isSubscribed != null && isSubscribed == true) {
                    _getData();
                  }
                }
                return KeyEventResult.handled;
              }
            } else if (shortsProvider.isSeasonFocuse) {
              if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                if (shortsProvider.seasonFocuseIndex == 0) {
                  _focusVideo(shortsProvider);
                } else {
                  shortsProvider.setSeasonFocuseIndex(
                      shortsProvider.seasonFocuseIndex - 1);
                }
                return KeyEventResult.handled;
              }

              if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                final totalSeason = showDetailsProvider
                        .contentDetailModel.result?.first.season?.length ??
                    0;

                if (shortsProvider.seasonFocuseIndex < totalSeason - 1) {
                  shortsProvider.setSeasonFocuseIndex(
                      shortsProvider.seasonFocuseIndex + 1);
                }
                return KeyEventResult.handled;
              }

              if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                _focusGrid(shortsProvider);
                return KeyEventResult.handled;
              }

              if (event.logicalKey == LogicalKeyboardKey.select ||
                  event.logicalKey == LogicalKeyboardKey.enter) {
                if (shortsProvider.seasonFocuseIndex !=
                    shortsProvider.selectedSeason) {
                  shortsProvider
                      .setSelectedSeason(shortsProvider.seasonFocuseIndex);
                  shortsProvider.setSelectedEpisode(0);

                  getAllEpisode(
                    shortsProvider.seasonFocuseIndex,
                    showDetailsProvider.contentDetailModel.result?[0].season,
                  );
                }
                return KeyEventResult.handled;
              }
            } else {
              const int columns = 4;

              final totalEpisodes =
                  shortsProvider.episodeBySeasonModel.result?.length ?? 0;

              final int index = shortsProvider.focuedEpisodeIndex;
              final int row = index ~/ columns;
              final int col = index % columns;

              // ⬅ LEFT
              if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
                if (col == 0) {
                  _focusVideo(shortsProvider);
                } else {
                  shortsProvider.setFocuedEpisodeIndex(index - 1);
                }
                return KeyEventResult.handled;
              }

              // ➡ RIGHT
              if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
                final nextIndex = index + 1;
                if (nextIndex < totalEpisodes &&
                    (nextIndex ~/ columns) == row) {
                  shortsProvider.setFocuedEpisodeIndex(nextIndex);
                }
                return KeyEventResult.handled;
              }

              // ⬆ UP
              if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                final prevIndex = index - columns;
                if (prevIndex >= 0) {
                  shortsProvider.setFocuedEpisodeIndex(prevIndex);
                } else {
                  _focusSeason(shortsProvider);
                  shortsProvider
                      .setSeasonFocuseIndex(shortsProvider.selectedSeason);
                }
                return KeyEventResult.handled;
              }

              // ⬇ DOWN
              if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                final nextIndex = index + columns;
                if (nextIndex < totalEpisodes) {
                  shortsProvider.setFocuedEpisodeIndex(nextIndex);
                }
                return KeyEventResult.handled;
              }

              // ▶ SELECT
              if (event.logicalKey == LogicalKeyboardKey.select ||
                  event.logicalKey == LogicalKeyboardKey.enter) {
                if (index != shortsProvider.selectedEpisode) {
                  shortsProvider.setSelectedEpisode(index);
                }
                return KeyEventResult.handled;
              }
            }

            return KeyEventResult.ignored;
          },
          child: Row(
            children: [
              /// LEFT – VIDEO PLAYER
              Expanded(flex: 4, child: _videoPlayerSection()),

              /// CENTER – UP / DOWN
              SizedBox(width: 80, child: _navigationButtons()),

              /// RIGHT – DETAILS + EPISODES
              Expanded(flex: 3, child: _detailsSection()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoPlayerSection() {
    return Consumer<ShortsProvider>(
      builder: (_, provider, __) {
        if (provider.loading) {
          return const Center(child: CircularProgressIndicator());
        }

        final int episodeIndex = provider.selectedEpisode;
        final data = provider.episodeBySeasonModel.result?[episodeIndex];

        if (data?.isPremium == 1 && data?.isBuy != 1) {
          return AspectRatio(
            aspectRatio: 9 / 16,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MyNetworkImage(
                    imageUrl: data?.thumbnail ?? "",
                    fit: BoxFit.contain,
                  ),
                ),
                Positioned(
                  left: 160,
                  right: 160,
                  top: 250,
                  bottom: 250,
                  child: Container(
                    height: 50,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.zero,

                      /// 🌈 Vertical Gradient (White → Green)
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          provider.videoFocuseIndex == 2 ? white : colorPrimary,
                          provider.videoFocuseIndex == 2 ? white : primaryDark,
                        ],
                      ),

                      /// Optional shadow (looks premium on TV)
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: MyText(
                      text: "Subscribe Now",
                      color: provider.videoFocuseIndex == 2
                          ? black
                          : white, // better contrast on white
                      fontsizeWeb: 18,
                      fontsizeNormal: 18,

                      fontweight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (data == null || data.video320 == null) {
          return const Center(child: Text("No video"));
        }

        /// ⚠️ Load video ONLY when episode changes
        if (_currentEpisodeIndex != episodeIndex) {
          _currentEpisodeIndex = episodeIndex;
          _initializePlayer(data.video320 ?? "");
        }

        if (_chewieController == null) {
          return const Center(child: CircularProgressIndicator());
        }

        return AspectRatio(
          aspectRatio: _chewieController!.aspectRatio ?? 9 / 16,
          child: Chewie(controller: _chewieController!),
        );
      },
    );
  }

  Widget _navigationButtons() {
    return Consumer<ShortsProvider>(builder: (_, provider, __) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _navButton(Icons.keyboard_arrow_up,
              provider.videoFocuseIndex == 0 && provider.isVideoFocuse),
          const SizedBox(height: 20),
          _navButton(Icons.keyboard_arrow_down,
              provider.videoFocuseIndex == 1 && provider.isVideoFocuse),
        ],
      );
    });
  }

  Widget _navButton(IconData icon, bool focused) {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: focused ? white : Colors.black54,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: focused ? black : white, size: 30),
    );
  }

  Widget _detailsSection() {
    return Consumer<ShortsProvider>(builder: (_, provider, __) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TvTitleArtwork(title:showDetailsProvider.contentDetailModel.result?.firstOrNull?.name ?? '',
              logoUrl:showDetailsProvider.contentDetailModel.result?.firstOrNull?.tvMetadata.titleLogo),
            /// DESCRIPTION
            provider.loading
                ? const ShimmerWidget.roundcorner(height: 30)
                : ExpandableText(
                    provider.episodeBySeasonModel
                            .result?[provider.selectedEpisode].description ??
                        "",
                    maxLines: 3,
                    expandText: "more",
                    collapseText: "less",
                    style: const TextStyle(color: Colors.white70),
                  ),

            const SizedBox(height: 20),

            /// EPISODES
            MyText(
              text: "Episodes",
              color: white,
              fontsizeNormal: 18,
              fontsizeWeb: 18,
              fontweight: FontWeight.w600,
            ),

            const SizedBox(height: 10),
            provider.loading
                ? const ShimmerWidget.roundcorner(height: 50)
                : _episodeTabs(provider),
            const SizedBox(height: 10),
            provider.loading
                ? const ShimmerWidget.roundcorner(height: 50)
                : Expanded(child: _episodeGrid()),
          ],
        ),
      );
    });
  }

  Widget _episodeTabs(ShortsProvider provider) {
    final seasons = showDetailsProvider.contentDetailModel.result?[0].season;

    return Row(
      children: List.generate(seasons?.length ?? 0, (index) {
        return Padding(
          padding: const EdgeInsets.only(right: 15),
          child: _tab(
            "Season ${index + 1}",
            index == provider.selectedSeason,
            provider.isSeasonFocuse && index == provider.seasonFocuseIndex,
          ),
        );
      }),
    );
  }

  Widget _tab(String title, bool selected, bool focused) {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
          borderRadius: BorderRadius.zero,
          border: Border.all(color: focused ? white : transparentColor)),
      child: Column(
        children: [
          MyText(
            text: title,
            color: selected ? white : Colors.white54,
            fontsizeNormal: 14,
            fontsizeWeb: 14,
          ),
          if (selected)
            Container(height: 2, width: 40, color: Colors.greenAccent),
        ],
      ),
    );
  }

  Widget _episodeGrid() {
    return Consumer<ShortsProvider>(
      builder: (_, provider, __) {
        final episodes = provider.episodeBySeasonModel.result ?? [];

        WidgetsBinding.instance.addPostFrameCallback((_) {
          _scrollToFocusedEpisode(provider.episodesFocuseIndex);
        });

        return GridView.builder(
          controller: _episodeScrollController,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.7,
          ),
          itemCount: episodes.length,
          itemBuilder: (context, index) {
            final isSelected = index == provider.selectedEpisode;
            final isFocused = !provider.isSeasonFocuse &&
                !provider.isVideoFocuse &&
                index == provider.focuedEpisodeIndex;
            final data = provider.episodeBySeasonModel.result?[index];
            final bool isLock = data?.isPremium == 1 && data?.isBuy != 1;
            return AnimatedScale(
              duration: const Duration(milliseconds: 180),
              scale: isFocused ? 1.08 : 1.0,
              child: Stack(
                children: [
                  /// 🔹 THUMBNAIL
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.zero,
                        border: Border.all(
                          color: isFocused ? white : Colors.transparent,
                          width: 3,
                        ),
                        color: Colors.grey.shade800,
                      ),
                      child: MyNetworkImage(
                        imageUrl: episodes[index].thumbnail ?? "",
                        fit: BoxFit.fill,
                      ),
                    ),
                  ),
                  if (isLock)
                    Positioned(
                      child: Center(
                        child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(124, 30, 30, 30),
                              borderRadius: BorderRadius.zero,
                            ),
                            child: const Icon(
                              Icons.lock,
                              color: white,
                            )),
                      ),
                    ),

                  /// 🔹 RUNNING LABEL (TOP LEFT)
                  if (isSelected && !isLock)
                    Positioned(
                      child: Center(
                        child: Container(
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(113, 80, 80, 80),
                              borderRadius: BorderRadius.zero,
                            ),
                            child: const Icon(
                              Icons.graphic_eq,
                              color: white,
                            )),
                      ),
                    ),

                  /// 🔹 EP NUMBER (BOTTOM RIGHT)
                  Positioned(
                    bottom: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: primaryDark,
                        borderRadius: BorderRadius.zero,
                      ),
                      child: MyText(
                        text: "${episodes[index].localEpisodeNumber ?? episodes[index].displayEpisodeNumber ?? index+1}",
                        color: white,
                        fontsizeNormal: 14,
                        fontsizeWeb: 14,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
