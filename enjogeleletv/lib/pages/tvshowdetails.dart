import 'package:enjogerere/widget/tv_details_cast.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_content_badges.dart';
import 'package:enjogerere/utils/tv_preview_preferences.dart';
// ignore_for_file: deprecated_member_use

import 'dart:developer';
import 'package:enjogerere/widget/season_bridge.dart';
import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/player_model.dart';
import 'package:enjogerere/pages/detailstabs.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:enjogerere/widget/episodebyseason.dart';
import 'package:enjogerere/players/player_video.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/provider/episodeprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/utils/sharedpre.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

import 'package:enjogerere/widget/tv_detail_scene.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere/utils/tv_player_route.dart';
import 'package:enjogerere/utils/tv_images.dart';

class TVShowDetails extends StatefulWidget {
  final int videoId, subVideoType, videoType, typeId;
  final String? title, thumbnail, landscape;
  const TVShowDetails(
    this.videoId,
    this.subVideoType,
    this.videoType,
    this.typeId, {
    super.key,
    this.provider,
    this.episodesProvider,
    this.title,
    this.thumbnail,
    this.landscape,
    required SidebarXController controller,
  }) : _controller = controller;

  final ShowDetailsProvider? provider;
  final EpisodeProvider? episodesProvider;
  final SidebarXController _controller;

  @override
  State<TVShowDetails> createState() => TVShowDetailsState();
}

class TVShowDetailsState extends State<TVShowDetails> {
  late ShowDetailsProvider showDetailsProvider;
  late HomeProvider homeProvider;
  final FocusNode _watchNowNode = FocusNode(debugLabel: 'Play title');
  int preSidebarExpanded = 1;
  bool _opening = false, _transitioning = false, _previewEnabled = true;
  late EpisodeProvider episodeProvider;
  int _currentSeasonId = 0;

  @override
  void initState() {
    super.initState();
    homeProvider = context.read<HomeProvider>();
    showDetailsProvider = widget.provider ?? ShowDetailsProvider();
    episodeProvider = widget.episodesProvider ?? EpisodeProvider();
    preSidebarExpanded = homeProvider.isSidebarExpanded;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      homeProvider.setSidebarExpanded(5);
      _watchNowNode.requestFocus();
    });
    _getData();
  }

  Future<void> _getData() async {
    Utils.getCurrencySymbol();

    // Check local cache for instant continue watching response
    final cachedEpisodeIdStr =
        await SharedPre().read("last_watched_episode_id_${widget.videoId}");
    final cachedSeasonPosStr =
        await SharedPre().read("last_watched_season_pos_${widget.videoId}");
    final cachedEpiPosStr =
        await SharedPre().read("last_watched_epi_pos_${widget.videoId}");

    if (cachedEpisodeIdStr != null &&
        cachedSeasonPosStr != null &&
        cachedEpiPosStr != null) {
      final int cachedSeasonPos = int.tryParse(cachedSeasonPosStr) ?? 0;
      final int cachedEpiPos = int.tryParse(cachedEpiPosStr) ?? -1;
      if (cachedEpiPos != -1) {
        showDetailsProvider.seasonPos = cachedSeasonPos;
        showDetailsProvider.mCurrentEpiPos = cachedEpiPos;
        if (mounted) setState(() {});
      }
    }

    await showDetailsProvider.getSectionDetails(
        widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    if (!mounted) return;
    await showDetailsProvider.getRelatedDetails(
      showDetailsProvider.contentDetailModel.result?.firstOrNull?.typeId ?? 0,
      widget.videoType,
      widget.videoId,
      widget.subVideoType,
    );
    if (!mounted) return;
    final result = showDetailsProvider.contentDetailModel.result;
    final season =
        showDetailsProvider.contentDetailModel.result?.isNotEmpty == true
            ? showDetailsProvider.contentDetailModel.result!.first.season
            : null;

    if (result != null &&
        result.isNotEmpty &&
        season != null &&
        season.isNotEmpty) {
      // If we are not already tracking a selected season, find the latest one with watch progress
      if (showDetailsProvider.seasonPos == 0 &&
          showDetailsProvider.mCurrentEpiPos == -1) {
        int targetSeasonIndex = 0;
        int targetEpisodeIndex = -1;
        bool foundProgress = false;

        // Scan all seasons concurrently to see which one has the last watched episode
        final List<EpisodeProvider> providers =
            List.generate(season.length, (_) => EpisodeProvider());
        // Bound season discovery to two requests at a time on TV hardware.
        for (int start = 0; start < season.length; start += 2) {
          if (!mounted) return;
          await Future.wait([for (int i = start; i < season.length && i < start + 2; i++)
            providers[i].getEpisodeBySeason(season[i].id ?? 0, widget.videoId)]);
        }
        if (!mounted) return;

        // Find the latest season/episode with progress
        for (int sIdx = season.length - 1; sIdx >= 0; sIdx--) {
          final epModel = providers[sIdx].episodeBySeasonModel;
          final eps = epModel.result ?? [];
          for (int eIdx = eps.length - 1; eIdx >= 0; eIdx--) {
            final st = eps[eIdx].stopTime ?? 0;
            if (st > 0) {
              targetSeasonIndex = sIdx;
              targetEpisodeIndex = eIdx;
              episodeProvider.episodeBySeasonModel = epModel;
              foundProgress = true;
              break;
            }
          }
          if (foundProgress) break;
        }

        showDetailsProvider.seasonPos = targetSeasonIndex;
        showDetailsProvider.mCurrentEpiPos = targetEpisodeIndex;
        _currentSeasonId = season[targetSeasonIndex].id ?? 0;

        if (!foundProgress) {
          // If no progress found, default to season index 0
          episodeProvider.episodeBySeasonModel =
              providers[0].episodeBySeasonModel;
        }
        await showDetailsProvider
            .setEpisodeBySeason(episodeProvider.episodeBySeasonModel, fresh: episodeProvider.hasFreshResponse);
        for (final provider in providers) {
          provider.dispose();
        }
      } else {
        // If the user has already navigated or selected a season, preserve it!
        int targetSeasonIndex = 0;
        if (showDetailsProvider.seasonPos >= 0 &&
            showDetailsProvider.seasonPos < season.length) {
          targetSeasonIndex = showDetailsProvider.seasonPos;
        }
        _currentSeasonId = season[targetSeasonIndex].id ?? 0;
        await episodeProvider.getEpisodeBySeason(
            _currentSeasonId, widget.videoId);
        await showDetailsProvider
            .setEpisodeBySeason(episodeProvider.episodeBySeasonModel, fresh: episodeProvider.hasFreshResponse);
      }
    }

  }

  @override
  void dispose() {
    TvImagePreloader.cancel(this);
    _watchNowNode.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeProvider.setSidebarExpanded(preSidebarExpanded);
    });
    if (widget.provider == null) showDetailsProvider.dispose();
    if (widget.episodesProvider == null) episodeProvider.dispose();
    super.dispose();
  }

  Future<void> getAllEpisode(int position, List<Season>? seasonList) async {
    log("position ====> $position");
    log("seasonList seasonID ====> ${seasonList?[position].id}");
    await episodeProvider.getEpisodeBySeason(
        seasonList?[position].id ?? 0, widget.videoId);
    if (episodeProvider.episodeBySeasonModel.status == 200) {
      if (episodeProvider.episodeBySeasonModel.result != null) {
        debugPrint(
            "mCurrentEpiPos ====> ${showDetailsProvider.mCurrentEpiPos}");
        if (showDetailsProvider.mCurrentEpiPos == -1) {
          return;
        }
        /* Set-up Subtitle URLs */
        Utils.setSubtitleURLs(
          subtitleUrl1: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].subtitle1 ??
              ""),
          subtitleUrl2: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].subtitle2 ??
              ""),
          subtitleUrl3: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].subtitle3 ??
              ""),
          subtitleLang1: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].subtitleLang1 ??
              ""),
          subtitleLang2: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].subtitleLang2 ??
              ""),
          subtitleLang3: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].subtitleLang3 ??
              ""),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<
          ShowDetailsProvider>.value(
      value: showDetailsProvider,
      child: AnimatedBuilder(
          animation: Listenable.merge([showDetailsProvider, episodeProvider, TvPreviewPreferences.instance]),
          builder: (context, _) {
            final result = showDetailsProvider.contentDetailModel.result;
            final detail = result?.isNotEmpty == true ? result!.first : null;
            final canPreview = TvPreviewPreferences.instance.allowed &&
                tvPreviewUri(detail?.trailerUrl ?? '', detail?.trailerType ?? '') != null;
            final canPlay =
                (episodeProvider.episodeBySeasonModel.result?.isNotEmpty ??
                    false);
            return Scaffold(
                backgroundColor: appBgColor,
                body: TvDetailScene(
                  titleLogo: detail?.tvMetadata.titleLogo,titleLogoFallback:detail?.tvMetadata.titleLogoFallback,vjName:detail?.tvMetadata.vjName,
                  badges: TvContentBadges(metadata:detail?.tvMetadata ?? const TvTileMetadata(),showLanguage:false),
                  title: detail?.name ?? widget.title ?? '',
                  description: detail?.description ?? '',
                  artwork: tvFirstArtwork([detail?.landscape,widget.landscape,detail?.thumbnail,widget.thumbnail]),
                  fallbackArtwork: tvFirstArtwork([detail?.thumbnail,widget.thumbnail]),
                  metadata: [
                    if (detail?.releaseDate?.isNotEmpty == true)
                      detail!.releaseDate!,
                    if (detail?.languageName?.isNotEmpty == true)
                      '${detail!.languageName}',
                    if (detail?.isPremium == 1) 'Subscription',
                    if (detail?.isRent == 1) 'Rental'
                  ].join('  ·  '),
                  loading: showDetailsProvider.loading && detail == null,
                  trailer: detail?.trailerUrl ?? '',
                  trailerType: detail?.trailerType ?? '',
                  previewEnabled: _previewEnabled,
                  transitioning: _transitioning,
                  onBack: () => Navigator.maybePop(context),
                  actions: [
                    TvActionButton(
                        focusNode: _watchNowNode,
                        primary: true,
                        label: widget.videoType == 5
                            ? 'Watch trailer'
                            : (canPlay ? 'Play episode' : 'View episodes'),
                        icon: Icons.play_arrow_rounded,
                        onPressed: detail == null
                            ? null
                            : () => (widget.videoType == 5
                                ? openPlayer('Trailer')
                                : (canPlay
                                    ? openPlayer('Show')
                                    : _openTabs(3)))),
                    if (detail != null && widget.videoType != 5) ...[
                      if ((showDetailsProvider.mCurrentEpiPos >= 0))
                        TvActionButton(
                            label: 'Start over',
                            icon: Icons.restart_alt_rounded,
                            onPressed: () => openPlayer('startOver')),
                      TvActionButton(
                          label: detail.isBookmark == 1 ? 'Saved' : 'Watchlist',
                          icon: Icons.bookmark_border_rounded,
                          onPressed: () async {
                            if (Constant.userID == null) {
                              Utils.openLogin(
                                  context: context,
                                  controller: widget._controller);
                              return;
                            }
                            await showDetailsProvider.setBookMark(
                                context,
                                widget.typeId,
                                widget.videoType,
                                widget.videoId,
                                0,
                                widget.subVideoType);
                          }),
                      _buildRentBtn(),
                    ],
                    if (detail?.trailerUrl?.isNotEmpty == true)
                      TvActionButton(
                          label: canPreview
                              ? (_previewEnabled ? 'Stop preview' : 'Preview')
                              : 'Watch trailer',
                          icon: Icons.ondemand_video_rounded,
                          onPressed: () {
                            if (canPreview) {
                              setState(
                                  () => _previewEnabled = !_previewEnabled);
                            } else {
                              openPlayer('Trailer');
                            }
                          }),
                  ],
                  sections: [
                    // Keep episodes on the same details route; no redundant series title.
                    if (detail != null && widget.videoType != 5 && detail.season?.isNotEmpty == true) ...[
                      ChangeNotifierProvider<EpisodeProvider>.value(
                        value:episodeProvider,
                        child:SizedBox(height:440,child:EpisodeBySeason(
                          widget.videoId,widget.typeId,widget.subVideoType,
                          showDetailsProvider.seasonPos,detail.season,detail,
                          controller:widget._controller,externalBackdrop:true))),
                      const SizedBox(height:18),
                    ],
                    // Do not promote recommendations ahead of the episode catalogue.
                    if (detail != null && (widget.videoType == 5 || canPlay))
                      TvActionButton(label:'Customers also watched',icon:Icons.grid_view_rounded,onPressed:()=>_openTabs(1)),
                    // Related content owns a separate bounded hero in TabItems.
                    const SizedBox(height:16),
                    TvActionButton(label:'Cast & Crew',icon:Icons.people_outline,onPressed:()=>_openTabs(2)),
                    TvDetailsCast(people:detail?.cast ?? [],onSelect:(index)=>_openTabs(2,castIndex:index)),
                  ],
                ));
          }));

  Future<void> _openTabs(int tab,{int castIndex=0}) async {
    if (_opening) return;
    _opening = true;
    final originFocus=FocusManager.instance.primaryFocus;
    try {
      await TvPreviewSession.stopAll();
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => MultiProvider(
                      providers: [
                        ChangeNotifierProvider<ShowDetailsProvider>.value(
                            value: showDetailsProvider),
                        ChangeNotifierProvider<EpisodeProvider>.value(
                            value: episodeProvider),
                      ],
                      child: TabItems(
                          pageId: 2,
                          tabId: tab,initialCastIndex:castIndex,
                          videoId: widget.videoId,
                          subVideoType: widget.subVideoType,
                          videoType: widget.videoType,
                          typeId: widget.typeId,
                          controller: widget._controller))));
    } finally {
      _opening = false;
      if (mounted) {
        homeProvider.setSidebarExpanded(5);
        if(originFocus?.context!=null)originFocus!.requestFocus();else _watchNowNode.requestFocus();
      }
    }
  }

  Widget _buildRentBtn() {
    if ((showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.isPremium ??
                0) ==
            1 &&
        (showDetailsProvider.contentDetailModel.result?.firstOrNull?.isRent ??
                0) ==
            1) {
      if ((showDetailsProvider.contentDetailModel.result?.firstOrNull?.isBuy ??
                  0) ==
              1 ||
          (showDetailsProvider
                      .contentDetailModel.result?.firstOrNull?.rentBuy ??
                  0) ==
              1) {
        return const SizedBox.shrink();
      } else {
        return FocusBase(
          focusColor: gray.withValues(alpha: 0.5),
          onFocus: (isFocused) {},
          onPressed: () async {
            if (Constant.userID != null) {
              dynamic isRented = await Utils.paymentForRent(
                context: context,
                videoId: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.id
                        .toString() ??
                    '',
                rentPrice: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.price
                        .toString() ??
                    '',
                vTitle: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.name
                        .toString() ??
                    '',
                typeId: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.typeId
                        .toString() ??
                    '',
                vType: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.videoType
                        .toString() ??
                    '',
              );
              if (isRented != null && isRented == true) {
                _getData();
              }
            } else {
              Utils.openLogin(context: context, controller: widget._controller);
            }
          },
          child: _buildFeatureBtn(
            icon: 'ic_store.png',
            title:
                "Rent at just\n${Constant.currencySymbol}${showDetailsProvider.contentDetailModel.result?.firstOrNull?.price ?? 0}",
            multilanguage: false,
          ),
        );
      }
    } else if ((showDetailsProvider
                .contentDetailModel.result?.firstOrNull?.isRent ??
            0) ==
        1) {
      if ((showDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.rentBuy ??
              0) ==
          1) {
        return const SizedBox.shrink();
      } else {
        return FocusBase(
          focusColor: gray.withValues(alpha: 0.5),
          onFocus: (isFocused) {},
          onPressed: () async {
            if (Constant.userID != null) {
              dynamic isRented = await Utils.paymentForRent(
                context: context,
                videoId: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.id
                        .toString() ??
                    '',
                rentPrice: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.price
                        .toString() ??
                    '',
                vTitle: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.name
                        .toString() ??
                    '',
                typeId: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.typeId
                        .toString() ??
                    '',
                vType: showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.videoType
                        .toString() ??
                    '',
              );
              if (isRented != null && isRented == true) {
                _getData();
              }
            } else {
              Utils.openLogin(context: context, controller: widget._controller);
            }
          },
          child: _buildFeatureBtn(
            icon: 'ic_store.png',
            title:
                "Rent at just\n${Constant.currencySymbol}${showDetailsProvider.contentDetailModel.result?.firstOrNull?.price ?? 0}",
            multilanguage: false,
          ),
        );
      }
    } else {
      return const SizedBox.shrink();
    }
  }

  Widget _buildFeatureBtn(
          {required String icon,
          required String title,
          required bool multilanguage}) =>
      TvGlassSurface(
          elevated: false,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            MyImage(imagePath: icon, width: 20, height: 20),
            const SizedBox(width: 8),
            MyText(
                text: title,
                multilanguage: multilanguage,
                color: white,
                fontsizeNormal: 14,
                fontsizeWeb: 14,
                fontweight: FontWeight.w600)
          ]));

  Future<void> openPlayer(String playType) async {
    if (_opening) return;
    _opening = true;
    setState(() => _transitioning = true);
    try {
      await TvPreviewSession.stopAll();
      if (!mounted) return;
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      await _openAuthorizedPlayer(playType);
    } finally {
      _opening = false;
      if (mounted) {
        setState(() => _transitioning = false);
        _watchNowNode.requestFocus();
      }
    }
  }

  Future<void> _offerNextSeason(int completedSeasonPosition) async {
    final results = showDetailsProvider.contentDetailModel.result;
    final seasons =
        results == null || results.isEmpty ? null : results.first.season;
    final nextPosition = completedSeasonPosition + 1;
    if (seasons == null || nextPosition >= seasons.length || !mounted) return;
    final nextSeason = seasons[nextPosition];
    final nextSeasonId = nextSeason.id;
    if (nextSeasonId == null || nextSeasonId <= 0) return;
    final probe = EpisodeProvider();
    try {
      await probe.getEpisodeBySeason(nextSeasonId, widget.videoId);
      if (!mounted || showDetailsProvider.seasonPos != completedSeasonPosition)
        return;
      final episodes = probe.episodeBySeasonModel.result;
      if (probe.episodeBySeasonModel.status != 200 ||
          episodes == null ||
          episodes.isEmpty) return;
      final first = episodes.first;
      final show = showDetailsProvider.contentDetailModel.result!.first;
      final allowed = Constant.userID != null &&
          ((first.isPremium ?? 0) != 1 ||
              (first.isBuy ?? 0) == 1 ||
              ((show.isRent ?? 0) == 1 && (show.rentBuy ?? 0) == 1)) &&
          ((show.isRent ?? 0) != 1 ||
              (show.rentBuy ?? 0) == 1 ||
              (first.isBuy ?? 0) == 1);
      if (!allowed || (first.video320 ?? '').isEmpty) return;
      final play = await showSeasonBridge(context,
          seasonName: (nextSeason.name ?? '').trim().isEmpty
              ? 'Season ${nextPosition + 1}'
              : nextSeason.name!);
      if (!mounted || !play) return;
      showDetailsProvider.mCurrentEpiPos = 0;
      await showDetailsProvider.setSeasonPosition(nextPosition);
      _currentSeasonId = nextSeasonId;
      await episodeProvider.getEpisodeBySeason(nextSeasonId, widget.videoId);
      if (!mounted) return;
      await showDetailsProvider
          .setEpisodeBySeason(episodeProvider.episodeBySeasonModel, fresh: episodeProvider.hasFreshResponse);
      showDetailsProvider.mCurrentEpiPos = 0;
      if ((episodeProvider.episodeBySeasonModel.result?.isNotEmpty ?? false)) {
        await openPlayer('Show'); // Reuses login/subscription/rent guards.
      }
    } catch (error) {
      log('Next season unavailable: $error');
    } finally {
      probe.dispose();
      if (mounted) _watchNowNode.requestFocus();
    }
  }

  Future<void> _openAuthorizedPlayer(String playType) async {
    debugPrint(
        "mCurrentEpiPos ========> ${showDetailsProvider.mCurrentEpiPos}");

    /* CHECK SUBSCRIPTION */
    if (playType != "Trailer") {
      bool? isPrimiumUser = await _checkSubsRentLogin();
      debugPrint("isPrimiumUser =============> $isPrimiumUser");
      if (!isPrimiumUser) return;
    }
    /* CHECK SUBSCRIPTION */

    if ((episodeProvider.episodeBySeasonModel.result?.length ?? 0) > 0) {
      final count = episodeProvider.episodeBySeasonModel.result!.length;
      if (showDetailsProvider.mCurrentEpiPos < 0 ||
          showDetailsProvider.mCurrentEpiPos >= count)
        showDetailsProvider.mCurrentEpiPos = 0;
      int epiID = (episodeProvider.episodeBySeasonModel
              .result?[showDetailsProvider.mCurrentEpiPos].id ??
          0);
      int showID = (episodeProvider.episodeBySeasonModel
              .result?[showDetailsProvider.mCurrentEpiPos].showId ??
          0);
      int vType = widget.videoType;
      int vTypeID = widget.typeId;
      int stopTime;
      if (playType == "startOver" || playType == "Trailer") {
        stopTime = 0;
      } else {
        stopTime = (episodeProvider.episodeBySeasonModel
                .result?[showDetailsProvider.mCurrentEpiPos].stopTime ??
            0);
      }
      final currentEp = episodeProvider
          .episodeBySeasonModel.result?[showDetailsProvider.mCurrentEpiPos];
      String videoThumb = tvFirstArtwork([showDetailsProvider.contentDetailModel.result?.firstOrNull?.landscape,widget.landscape,showDetailsProvider.contentDetailModel.result?.firstOrNull?.thumbnail,widget.thumbnail,currentEp?.landscape]);
      debugPrint("epiID ========> $epiID");
      debugPrint("showID =======> $showID");
      debugPrint("vType ========> $vType");
      debugPrint("vTypeID ======> $vTypeID");
      debugPrint("stopTime =====> $stopTime");
      debugPrint("videoThumb ===> $videoThumb");

      String vUrl = '', vUploadType = '';
      if (playType == "Trailer") {
        vUploadType = (showDetailsProvider
                .contentDetailModel.result?.firstOrNull?.trailerType ??
            "");
        vUrl = (showDetailsProvider
                .contentDetailModel.result?.firstOrNull?.trailerUrl ??
            "");
      } else {
        /* Set-up Quality URLs */
        Utils.setQualityURLs(
          video320: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].video320 ??
              ""),
          video480: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].video480 ??
              ""),
          video720: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].video720 ??
              ""),
          video1080: (episodeProvider.episodeBySeasonModel
                  .result?[showDetailsProvider.mCurrentEpiPos].video1080 ??
              ""),
        );

        vUrl = (episodeProvider.episodeBySeasonModel
                .result?[showDetailsProvider.mCurrentEpiPos].video320 ??
            "");
        vUploadType = (episodeProvider.episodeBySeasonModel
                .result?[showDetailsProvider.mCurrentEpiPos].videoUploadType ??
            "");
      }

      debugPrint("vUploadType ===> $vUploadType");
      debugPrint("stopTime ===> $stopTime");

      if (!mounted) return;
      if (vUrl.isEmpty) {
        if (playType == "Trailer") {
          Utils.showSnackbar(context, "info", "trailer_not_found", true);
        } else {
          Utils.showSnackbar(context, "info", "video_not_found", true);
        }
        return;
      }

      if (!mounted) return;

      // For Show playback: open PlayerVideo directly with episodeList + currentEpiPos
      // so the next-episode countdown can navigate correctly without going back here.
      if (playType == "Show") {
        // Build the typed episode list from the already-loaded episode data
        final rawEpisodes = episodeProvider.episodeBySeasonModel.result ?? [];
        final episodeList = rawEpisodes
            .map((ep) => EpisodeItem(
                  id: ep.id,
                  video320: ep.video320,
                  videoUrl: ep.video320,
                  stopTime: ep.stopTime,
                  videoUploadType: ep.videoUploadType,
                  landscape: ep.landscape?.isNotEmpty==true?ep.landscape:ep.thumbnail,
                  description:ep.description,episodeNumber:ep.localEpisodeNumber ?? ep.displayEpisodeNumber ?? rawEpisodes.indexOf(ep)+1,
                  name: ep.name,
                ))
            .toList();

        final showResult =
            showDetailsProvider.contentDetailModel.result?.firstOrNull;
        final showName = showResult?.name ?? "";
        final seasonName = (showResult?.season != null &&
                showResult!.season!.isNotEmpty &&
                showDetailsProvider.seasonPos >= 0 &&
                showDetailsProvider.seasonPos < showResult.season!.length)
            ? showResult.season![showDetailsProvider.seasonPos].name ?? ""
            : "";
        int seasonNum = showDetailsProvider.seasonPos + 1;
        final RegExp regex = RegExp(r'\d+');
        final match = regex.firstMatch(seasonName);
        if (match != null) {
          seasonNum = int.tryParse(match.group(0)!) ?? seasonNum;
        }

        final currentEp = rawEpisodes[showDetailsProvider.mCurrentEpiPos];
        final currentEpName = currentEp.name ?? "";
        int currentEpNum = currentEp.localEpisodeNumber ?? currentEp.displayEpisodeNumber ?? showDetailsProvider.mCurrentEpiPos+1;

        String releaseYear = "";
        final releaseDate = showResult?.releaseDate ?? "";
        if (releaseDate.isNotEmpty) {
          final parts = releaseDate.split("-");
          if (parts.isNotEmpty && parts[0].length == 4) {
            releaseYear = parts[0];
          }
        }

        final playerModel = PlayerModel(
          enableSeasonBridge:
              episodeProvider.episodeBySeasonModel.morePage != true &&
                  (episodeProvider.episodeBySeasonModel.totalRows ??
                          rawEpisodes.length) <=
                      rawEpisodes.length,
          playType: "Show",
          videoId: epiID,
          videoType: vType,
          typeId: vTypeID,
          otherId: showID,
          videoUrl: vUrl,
          stopTime: stopTime,
          vUploadType: vUploadType,
          videoThumb: videoThumb,
          subvideoType: widget.subVideoType,
          currentEpiPos: showDetailsProvider.mCurrentEpiPos,
          episodeList: episodeList,
          videoTitle: showName,
          description:currentEp?.description,titleLogo:showDetailsProvider.contentDetailModel.result?.firstOrNull?.tvMetadata.titleLogo,
          episodeName: currentEpName,
          seasonNumber: seasonNum,
          episodeNumber: currentEpNum,
          releaseYear: releaseYear,
        );

        dynamic isContinue = await Navigator.push(
          context,
          TvPlayerRoute(
            builder: (context) => PlayerVideo(playerModel: playerModel),
          ),
        );

        if (!mounted) return;
        if (isContinue is SeasonPlaybackCompleted &&
            isContinue.showId == widget.videoId) {
          _opening = false;
          if (mounted) setState(() => _transitioning = false);
          await _offerNextSeason(showDetailsProvider.seasonPos);
          return;
        }
        debugPrint("isContinue ===> $isContinue");
        if (isContinue != null && isContinue == true) {
          // refresh details and the episodes for the current season
          await _getData();
        }
        return;
      }

      // For Trailer and other types: use the existing Utils.openPlayer
      dynamic isContinue = await Utils.openPlayer(
        context: context,
        playType: playType == "Trailer" ? "Trailer" : "Show",
        videoId: epiID,
        videoType: vType,
        subVideoType: widget.subVideoType,
        typeId: vTypeID,
        otherId: showID,
        videoUrl: vUrl,
        trailerUrl: vUrl,
        uploadType: vUploadType,
        videoThumb: videoThumb,
        vStopTime: stopTime,
      );

      debugPrint("isContinue ===> $isContinue");
      if (isContinue != null && isContinue == true) {
        await _getData();
        if (_currentSeasonId > 0) {
          await episodeProvider.getEpisodeBySeason(
              _currentSeasonId, widget.videoId);
          await showDetailsProvider
              .setEpisodeBySeason(episodeProvider.episodeBySeasonModel, fresh: episodeProvider.hasFreshResponse);
        }
        if (mounted) setState(() {});
      }
    } else {
      String? vUrl, vUploadType;
      if (playType == "Trailer") {
        int? stopTime = 0;
        String? videoThumb = tvFirstArtwork([showDetailsProvider.contentDetailModel.result?.firstOrNull?.landscape,widget.landscape,showDetailsProvider.contentDetailModel.result?.firstOrNull?.thumbnail,widget.thumbnail]);
        debugPrint("stopTime =====> $stopTime");
        debugPrint("videoThumb ===> $videoThumb");
        Utils.clearQualitySubtitle();
        vUploadType = (showDetailsProvider
                .contentDetailModel.result?.firstOrNull?.trailerType ??
            "");
        vUrl = (showDetailsProvider
                .contentDetailModel.result?.firstOrNull?.trailerUrl ??
            "");

        debugPrint("vUploadType ===> $vUploadType");
        debugPrint("stopTime ===> $stopTime");

        if (!mounted) return;
        if (vUrl.isEmpty || vUrl == "") {
          Utils.showSnackbar(context, "info", "trailer_not_found", true);
          return;
        }

        if (!mounted) return;
        await Utils.openPlayer(
          context: context,
          playType: "Trailer",
          videoId: 0,
          videoType: 0,
          typeId: 0,
          otherId: 0,
          subVideoType: widget.subVideoType,
          videoUrl: vUrl,
          trailerUrl: vUrl,
          uploadType: vUploadType,
          videoThumb: videoThumb,
          vStopTime: stopTime,
        );
      } else {
        if (!mounted) return;
        Utils.showSnackbar(context, "info", "episode_not_found", true);
      }
    }
  }

  Future<bool> _checkSubsRentLogin() async {
    if (Constant.userID != null) {
      if ((showDetailsProvider
                      .contentDetailModel.result?.firstOrNull?.isPremium ??
                  0) ==
              1 &&
          (showDetailsProvider.contentDetailModel.result?.firstOrNull?.isRent ??
                  0) ==
              1) {
        if ((showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.isBuy ??
                    0) ==
                1 ||
            (showDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.rentBuy ??
                    0) ==
                1) {
          return true;
        } else {
          dynamic isSubscribed = await Utils.openSubscription(
            context: context,
            controller: widget._controller,
          );
          if (isSubscribed != null && isSubscribed == true) {
            _getData();
          }
          return false;
        }
      } else if ((showDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.isPremium ??
              0) ==
          1) {
        if ((showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.isBuy ??
                0) ==
            1) {
          return true;
        } else {
          dynamic isSubscribed = await Utils.openSubscription(
            context: context,
            controller: widget._controller,
          );
          if (isSubscribed != null && isSubscribed == true) {
            _getData();
          }
          return false;
        }
      } else if ((showDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.isRent ??
              0) ==
          1) {
        if ((showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.rentBuy ??
                0) ==
            1) {
          return true;
        } else {
          dynamic isRented = await Utils.paymentForRent(
            context: context,
            videoId: showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.id
                    .toString() ??
                '',
            rentPrice: showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.price
                    .toString() ??
                '',
            vTitle: showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.name
                    .toString() ??
                '',
            typeId: showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.typeId
                    .toString() ??
                '',
            vType: showDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.videoType
                    .toString() ??
                '',
          );
          if (isRented != null && isRented == true) {
            _getData();
          }
          return false;
        }
      } else {
        return true;
      }
    } else {
      Utils.openLogin(context: context, controller: widget._controller);
      return false;
    }
  }
}
