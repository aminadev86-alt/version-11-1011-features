import 'package:enjogerere/widget/tv_details_cast.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_content_badges.dart';
import 'package:enjogerere/utils/tv_preview_preferences.dart';
// ignore_for_file: deprecated_member_use

import 'package:enjogerere/pages/detailstabs.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/widget/focusbase.dart';

import 'package:flutter/foundation.dart';

import 'package:enjogerere/provider/videodetailsprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/model/content_title_identity.dart';

import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

import 'package:enjogerere/widget/tv_detail_scene.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere/utils/tv_images.dart';

class TVMovieDetails extends StatefulWidget {
  final int videoId, subVideoType, videoType, typeId;
  final String? title, thumbnail, landscape;
  const TVMovieDetails(
    this.videoId,
    this.subVideoType,
    this.videoType,
    this.typeId, {
    super.key,
    this.provider,
    this.title,
    this.thumbnail,
    this.landscape,
    required SidebarXController controller,
  }) : _controller = controller;

  final VideoDetailsProvider? provider;
  final SidebarXController _controller;

  @override
  State<TVMovieDetails> createState() => TVMovieDetailsState();
}

class TVMovieDetailsState extends State<TVMovieDetails> {
  late VideoDetailsProvider videoDetailsProvider;
  late HomeProvider homeProvider;
  final FocusNode _watchNowNode = FocusNode(debugLabel: 'Play title');
  int preSidebarExpanded = 1;
  bool _opening = false, _transitioning = false, _previewEnabled = true;

  @override
  void initState() {
    super.initState();
    homeProvider = context.read<HomeProvider>();
    videoDetailsProvider = widget.provider ?? VideoDetailsProvider();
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
    await videoDetailsProvider.getContentDetails(
        widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);

    if (!mounted) return;
    if (videoDetailsProvider.contentDetailModel.status == 200) {
      if (videoDetailsProvider.contentDetailModel.result?.isNotEmpty == true) {
        /* Set-up Subtitle URLs */
        Utils.setSubtitleURLs(
          subtitleUrl1: (videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.subtitle1 ??
              ""),
          subtitleUrl2: (videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.subtitle2 ??
              ""),
          subtitleUrl3: (videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.subtitle3 ??
              ""),
          subtitleLang1: (videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.subtitleLang1 ??
              ""),
          subtitleLang2: (videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.subtitleLang2 ??
              ""),
          subtitleLang3: (videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.subtitleLang3 ??
              ""),
        );
      }
    }
    await videoDetailsProvider.getRelatedDetails(widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    if (!mounted) return;
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    TvImagePreloader.cancel(this);
    _watchNowNode.dispose();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeProvider.setSidebarExpanded(preSidebarExpanded);
    });
    if (widget.provider == null) videoDetailsProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<
          VideoDetailsProvider>.value(
      value: videoDetailsProvider,
      child: AnimatedBuilder(
          animation: Listenable.merge([videoDetailsProvider, TvPreviewPreferences.instance]),
          builder: (context, _) {
            final result = videoDetailsProvider.contentDetailModel.result;
            final detail = result?.isNotEmpty == true ? result!.first : null;
            final canPreview = TvPreviewPreferences.instance.allowed &&
                tvPreviewUri(detail?.trailerUrl ?? '', detail?.trailerType ?? '') != null;
            return Scaffold(
                backgroundColor: appBgColor,
                body: TvDetailScene(
                  titleLogo: detail?.tvMetadata.titleLogo,titleLogoFallback:detail?.tvMetadata.titleLogoFallback,vjName:detail?.tvMetadata.vjName,
                  badges: TvContentBadges(metadata:detail?.tvMetadata ?? const TvTileMetadata(),showLanguage:false),
                  title: ContentTitleIdentity.parse(detail?.name ?? widget.title ?? '',explicitPart:detail?.tvMetadata.part).title,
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
                  loading: videoDetailsProvider.loading && detail == null,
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
                            : ((detail?.stopTime ?? 0) > 60000
                                ? 'Continue watching'
                                : 'Play'),
                        icon: Icons.play_arrow_rounded,
                        onPressed: detail == null
                            ? null
                            : () => openPlayer(
                                widget.videoType == 5 ? 'Trailer' : 'Video')),
                    if (detail != null && widget.videoType != 5) ...[
                      if ((detail.stopTime ?? 0) > 0)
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
                            await videoDetailsProvider.setBookMark(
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
                        ChangeNotifierProvider<VideoDetailsProvider>.value(
                            value: videoDetailsProvider),
                      ],
                      child: TabItems(
                          pageId: 1,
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
    if ((videoDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.isPremium ??
                0) ==
            1 &&
        (videoDetailsProvider.contentDetailModel.result?.firstOrNull?.isRent ??
                0) ==
            1) {
      if ((videoDetailsProvider.contentDetailModel.result?.firstOrNull?.isBuy ??
                  0) ==
              1 ||
          (videoDetailsProvider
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
                videoId: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.id
                        .toString() ??
                    '',
                rentPrice: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.price
                        .toString() ??
                    '',
                vTitle: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.name
                        .toString() ??
                    '',
                typeId: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.typeId
                        .toString() ??
                    '',
                vType: videoDetailsProvider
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
                "Rent at just\n${Constant.currencySymbol}${videoDetailsProvider.contentDetailModel.result?.firstOrNull?.price ?? 0}",
            multilanguage: false,
          ),
        );
      }
    } else if ((videoDetailsProvider
                .contentDetailModel.result?.firstOrNull?.isRent ??
            0) ==
        1) {
      if ((videoDetailsProvider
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
                videoId: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.id
                        .toString() ??
                    '',
                rentPrice: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.price
                        .toString() ??
                    '',
                vTitle: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.name
                        .toString() ??
                    '',
                typeId: videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.typeId
                        .toString() ??
                    '',
                vType: videoDetailsProvider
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
                "Rent at just\n${Constant.currencySymbol}${videoDetailsProvider.contentDetailModel.result?.firstOrNull?.price ?? 0}",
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

  Future<void> _openAuthorizedPlayer(String playType) async {
    /* CHECK SUBSCRIPTION */
    if (playType != "Trailer") {
      bool? isPrimiumUser = await _checkSubsRentLogin();
      debugPrint("isPrimiumUser =============> $isPrimiumUser");
      if (!isPrimiumUser) return;
    }
    /* CHECK SUBSCRIPTION */
    debugPrint(
        "ID :===> ${(videoDetailsProvider.contentDetailModel.result?.firstOrNull?.id ?? 0)}");

    int? vID =
        (videoDetailsProvider.contentDetailModel.result?.firstOrNull?.id ?? 0);
    int? vType = (videoDetailsProvider
            .contentDetailModel.result?.firstOrNull?.videoType ??
        0);
    int? vTypeID = widget.typeId;

    int? stopTime;
    if (playType == "startOver" || playType == "Trailer") {
      stopTime = 0;
    } else {
      stopTime = (videoDetailsProvider
              .contentDetailModel.result?.firstOrNull?.stopTime ??
          0);
    }

    String? videoThumb = tvFirstArtwork([videoDetailsProvider.contentDetailModel.result?.firstOrNull?.landscape,widget.landscape,videoDetailsProvider.contentDetailModel.result?.firstOrNull?.thumbnail,widget.thumbnail]);

    String? vUrl, vUploadType;
    if (playType == "Trailer") {
      Utils.clearQualitySubtitle();
      vUploadType = (videoDetailsProvider
              .contentDetailModel.result?.firstOrNull?.trailerType ??
          "");
      vUrl = (videoDetailsProvider
              .contentDetailModel.result?.firstOrNull?.trailerUrl ??
          "");
    } else {
      /* Set-up Quality URLs */
      Utils.setQualityURLs(
        video320: (videoDetailsProvider
                .contentDetailModel.result?.firstOrNull?.video320 ??
            ""),
        video480: (videoDetailsProvider
                .contentDetailModel.result?.firstOrNull?.video480 ??
            ""),
        video720: (videoDetailsProvider
                .contentDetailModel.result?.firstOrNull?.video720 ??
            ""),
        video1080: (videoDetailsProvider
                .contentDetailModel.result?.firstOrNull?.video1080 ??
            ""),
      );

      vUrl = (videoDetailsProvider
              .contentDetailModel.result?.firstOrNull?.video320 ??
          "");
      vUploadType = (videoDetailsProvider
              .contentDetailModel.result?.firstOrNull?.videoUploadType ??
          "");
    }

    debugPrint("vUploadType ===> $vUploadType");
    debugPrint("stopTime ===> $stopTime");

    if (!mounted) return;
    if (vUrl.isEmpty || vUrl == "") {
      if (playType == "Trailer") {
        Utils.showSnackbar(context, "info", "trailer_not_found", true);
      } else {
        Utils.showSnackbar(context, "info", "video_not_found", true);
      }
      return;
    }

    final movieResult =
        videoDetailsProvider.contentDetailModel.result?.firstOrNull;
    final movieName = movieResult?.name ?? "";
    String releaseYear = "";
    final releaseDate = movieResult?.releaseDate ?? "";
    if (releaseDate.isNotEmpty) {
      final parts = releaseDate.split("-");
      if (parts.isNotEmpty && parts[0].length == 4) {
        releaseYear = parts[0];
      }
    }

    dynamic isContinue = await Utils.openPlayer(
      context: context,
      playType: playType == "Trailer" ? "Trailer" : "Video",
      videoId: vID,
      videoType: vType,
      typeId: vTypeID,
      subVideoType: widget.subVideoType,
      otherId: 0,
      videoUrl: vUrl,
      trailerUrl: vUrl,
      uploadType: vUploadType,
      videoThumb: videoThumb,
      vStopTime: stopTime,
      videoTitle: movieName,description:movieResult?.description,titleLogo:movieResult?.tvMetadata.titleLogo,contentPart:movieResult?.tvMetadata.part,
      releaseYear: releaseYear,
    );

    debugPrint("isContinue ===> $isContinue");
    if (isContinue != null && isContinue == true) {
      _getData();
    }
  }

  Future<bool> _checkSubsRentLogin() async {
    if (Constant.userID != null) {
      if ((videoDetailsProvider
                      .contentDetailModel.result?.firstOrNull?.isPremium ??
                  0) ==
              1 &&
          (videoDetailsProvider
                      .contentDetailModel.result?.firstOrNull?.isRent ??
                  0) ==
              1) {
        if ((videoDetailsProvider
                        .contentDetailModel.result?.firstOrNull?.isBuy ??
                    0) ==
                1 ||
            (videoDetailsProvider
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
      } else if ((videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.isPremium ??
              0) ==
          1) {
        if ((videoDetailsProvider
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
      } else if ((videoDetailsProvider
                  .contentDetailModel.result?.firstOrNull?.isRent ??
              0) ==
          1) {
        if ((videoDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.rentBuy ??
                0) ==
            1) {
          return true;
        } else {
          dynamic isRented = await Utils.paymentForRent(
            context: context,
            videoId: videoDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.id
                    .toString() ??
                '',
            rentPrice: videoDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.price
                    .toString() ??
                '',
            vTitle: videoDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.name
                    .toString() ??
                '',
            typeId: videoDetailsProvider
                    .contentDetailModel.result?.firstOrNull?.typeId
                    .toString() ??
                '',
            vType: videoDetailsProvider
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
