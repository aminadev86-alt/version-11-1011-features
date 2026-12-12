import 'package:flutter/services.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:enjogerere/widget/tv_focus_hero.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/utils/tv_preview_session.dart';
import 'package:enjogerere/utils/tv_player_route.dart';
// ignore_for_file: deprecated_member_use

import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/player_model.dart';
import 'package:enjogerere/players/player_video.dart';
import 'package:enjogerere/shimmer/shimmerwidget.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:responsive_grid_list/responsive_grid_list.dart';

import 'package:enjogerere/model/episodebyseasonmodel.dart' as episode;
import 'package:enjogerere/provider/episodeprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/dimens.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/myimage.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:expandable/expandable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sidebarx/sidebarx.dart';

class EpisodeBySeason extends StatefulWidget {
  final int? videoId, typeId, seasonPos, subVideoType;
  final List<Season>? seasonList;
  final dynamic sectionDetails;
  final bool externalBackdrop;
  const EpisodeBySeason(
    this.videoId,
    this.typeId,
    this.subVideoType,
    this.seasonPos,
    this.seasonList,
    this.sectionDetails, {
    super.key,this.externalBackdrop=false,
    required SidebarXController controller,
  }) : _controller = controller;

  final SidebarXController _controller;

  @override
  State<EpisodeBySeason> createState() => _EpisodeBySeasonState();
}

class _EpisodeBySeasonState extends State<EpisodeBySeason> {
  late EpisodeProvider episodeProvider;
  late ShowDetailsProvider showDetailsProvider;
  String? finalVUrl = "";
  Map<String, String> qualityUrlList = <String, String>{};
  int focusIndex = -1;
  int focusEpiIndex = -1;
  ScrollController? _scrollController;
  final FocusNode _seasonDropdownFocus=FocusNode(debugLabel:'tv-season-dropdown');
  final _episodeFocus=FocusNode();

  @override
  void initState() {
    episodeProvider = Provider.of<EpisodeProvider>(context, listen: false);
    showDetailsProvider =
        Provider.of<ShowDetailsProvider>(context, listen: false);
    _scrollController = ScrollController();

    getAllEpisode(widget.seasonPos ?? 0);
    super.initState();
  }

  @override
  void dispose() {
    TvImagePreloader.cancel(this);
    _scrollController?.dispose();
    _episodeFocus.dispose();
    _seasonDropdownFocus.dispose();
    super.dispose();
  }

  int _episodeGeneration=0;
  Future<void> getAllEpisode(int seasonPos) async {
    final generation=++_episodeGeneration;
    if(widget.seasonList==null||seasonPos<0||seasonPos>=widget.seasonList!.length)return;
    debugPrint("seasonPos =====EpisodeBySeason=======> ${widget.seasonPos}");
    debugPrint("videoId =====EpisodeBySeason=======> ${widget.videoId}");
    await episodeProvider.getEpisodeBySeason(
        widget.seasonList?[seasonPos].id ?? 0, widget.videoId);
    if(!mounted||generation!=_episodeGeneration)return;
    await showDetailsProvider
        .setEpisodeBySeason(episodeProvider.episodeBySeasonModel, fresh: episodeProvider.hasFreshResponse);
    await showDetailsProvider.setSeasonPosition(seasonPos);

    if (widget.seasonList != null &&
        seasonPos >= 0 &&
        seasonPos < widget.seasonList!.length) {
      episodeProvider.setSelectedSeason(widget.seasonList![seasonPos].id ?? 0);
    }

    // Scan for progress to auto-scroll and focus
    int targetIndex = 0;
    final episodes = episodeProvider.episodeBySeasonModel.result ?? [];
    for (int i = 0; i < episodes.length; i++) {
      if ((episodes[i].stopTime ?? 0) > 0) {
        targetIndex = i;
        break;
      }
    }

    _heroEpisode=targetIndex;
    focusEpiIndex = -1; // Only an actual focused row receives the selection frame.
    _precacheEpisodeImages(targetIndex);

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});

      if (_scrollController != null &&
          _scrollController!.hasClients &&
          targetIndex > 0) {
        double scrollOffset = targetIndex * (Constant.isTV ? 174.0 : 232.0); // 220 width + 12 separator
        double maxScroll = _scrollController!.position.maxScrollExtent;
        _scrollController!.animateTo(
          scrollOffset.clamp(0.0, maxScroll),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _precacheEpisodeImages([int start = 0]) {
    if (!mounted) return;
    final eps = episodeProvider.episodeBySeasonModel.result ?? [];
    TvImagePreloader.warm(this, context, [if(start<eps.length)TvImageSpec(eps[start].landscape ?? '',const Size(1280,720)),...eps.skip(start+1).take(3).map((ep) => TvImageSpec(ep.landscape ?? '', const Size(220, 124)))]);
  }

  @override
  Widget build(BuildContext context) {
    if (Constant.isTV) {
      return _buildUITV();
    } else {
      return _buildUIOther();
    }
  }

  Widget _buildUIOther() {
    return ResponsiveGridList(
      minItemWidth: 60,
      verticalGridSpacing: 6,
      horizontalGridSpacing: 8,
      minItemsPerRow: 1,
      maxItemsPerRow:
          (kIsWeb && MediaQuery.of(context).size.width > 720) ? 2 : 1,
      listViewBuilderOptions: ListViewBuilderOptions(
        shrinkWrap: true,
        cacheExtent: 400,
        physics: const NeverScrollableScrollPhysics(),
      ),
      children: List.generate(
        (episodeProvider.episodeBySeasonModel.result?.length ?? 0),
        (index) {
          return ExpandableNotifier(
            child: Wrap(
              children: [
                Container(
                  color: lightBlack,
                  child: ScrollOnExpand(
                    scrollOnExpand: true,
                    scrollOnCollapse: false,
                    child: ExpandablePanel(
                      theme: const ExpandableThemeData(
                        headerAlignment: ExpandablePanelHeaderAlignment.center,
                        tapBodyToCollapse: true,
                        tapBodyToExpand: true,
                      ),
                      collapsed: Container(
                        padding: const EdgeInsets.fromLTRB(15, 5, 15, 5),
                        constraints: const BoxConstraints(minHeight: 60),
                        child: Row(
                          mainAxisSize: MainAxisSize.max,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Column(
                              children: [
                                FocusBase(
                                  focusColor: gray.withValues(alpha: 0.5),
                                  onFocus: (isFocused) {},
                                  onPressed: () async {
                                          debugPrint("===> index $index");
                                          openPlayer(
                                              "Show",
                                              index,
                                              episodeProvider
                                                  .episodeBySeasonModel.result);
                                        },

                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.all(2.0),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.zero,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.zero,
                                      child: MyImage(
                                              fit: BoxFit.cover,
                                              height: 32,
                                              width: 32,
                                              imagePath: "play.png",
                                            ),
                                    ),
                                  ),
                                ),
                                (episodeProvider.episodeBySeasonModel
                                                .result?[index].videoDuration !=
                                            null &&
                                        (episodeProvider.episodeBySeasonModel
                                                    .result?[index].stopTime ??
                                                0) >
                                            0)
                                    ? Container(
                                        height: 2,
                                        width: 32,
                                        margin: const EdgeInsets.only(top: 8),
                                        child: LinearPercentIndicator(
                                          padding: const EdgeInsets.all(0),
                                          barRadius: const Radius.circular(2),
                                          lineHeight: 2,
                                          percent: Utils.getPercentage(
                                              episodeProvider
                                                      .episodeBySeasonModel
                                                      .result?[index]
                                                      .videoDuration ??
                                                  0,
                                              episodeProvider
                                                      .episodeBySeasonModel
                                                      .result?[index]
                                                      .stopTime ??
                                                  0),
                                          backgroundColor: secProgressColor,
                                          progressColor: colorPrimary,
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.max,
                                children: [
                                  MyText(
                                    color: white,
                                    text: episodeProvider.episodeBySeasonModel
                                            .result?[index].description ??
                                        "",
                                    textalign: TextAlign.start,
                                    fontsizeNormal: 13,
                                    fontsizeWeb: 15,
                                    multilanguage: false,
                                    fontweight: FontWeight.w500,
                                    maxline: 2,
                                    overflow: TextOverflow.ellipsis,
                                    fontstyle: FontStyle.normal,
                                  ),
                                  const SizedBox(height: 5),
                                  MyText(
                                    color: colorPrimary,
                                    text: ((episodeProvider
                                                    .episodeBySeasonModel
                                                    .result?[index]
                                                    .videoDuration ??
                                                0) >
                                            0)
                                        ? Utils.convertToColonText(
                                            episodeProvider
                                                    .episodeBySeasonModel
                                                    .result?[index]
                                                    .videoDuration ??
                                                0)
                                        : "-",
                                    textalign: TextAlign.start,
                                    fontsizeNormal: 12,
                                    fontsizeWeb: 12,
                                    fontweight: FontWeight.bold,
                                    maxline: 1,
                                    overflow: TextOverflow.ellipsis,
                                    fontstyle: FontStyle.normal,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      expanded: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          MyNetworkImage(
                            fit: BoxFit.fill,
                            imgHeight: Dimens.epiPoster,
                            imgWidth: MediaQuery.of(context).size.width,
                            imageUrl: (episodeProvider.episodeBySeasonModel
                                    .result?[index].landscape ??
                                ""),
                          ),
                          Container(
                            padding: const EdgeInsets.all(15),
                            child: MyText(
                              color: white,
                              text: episodeProvider.episodeBySeasonModel
                                      .result?[index].description ??
                                  "",
                              textalign: TextAlign.start,
                              fontstyle: FontStyle.normal,
                              fontsizeNormal: 13,
                              fontsizeWeb: 14,
                              maxline: 5,
                              overflow: TextOverflow.ellipsis,
                              fontweight: FontWeight.w500,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
                            child: Row(
                              mainAxisSize: MainAxisSize.max,
                              children: [
                                MyText(
                                  color: otherColor,
                                  text: ((episodeProvider
                                                  .episodeBySeasonModel
                                                  .result?[index]
                                                  .videoDuration ??
                                              0) >
                                          0)
                                      ? Utils.convertTimeToText(episodeProvider
                                              .episodeBySeasonModel
                                              .result?[index]
                                              .videoDuration ??
                                          0)
                                      : "-",
                                  textalign: TextAlign.start,
                                  fontsizeNormal: 13,
                                  fontsizeWeb: 14,
                                  fontweight: FontWeight.w600,
                                  maxline: 1,
                                  overflow: TextOverflow.ellipsis,
                                  fontstyle: FontStyle.normal,
                                ),
                                Container(
                                  margin: const EdgeInsets.only(left: 10),
                                  child: MyText(
                                    color: colorPrimary,
                                    text: "primetag",
                                    textalign: TextAlign.start,
                                    fontsizeNormal: 12,
                                    fontsizeWeb: 14,
                                    multilanguage: true,
                                    fontweight: FontWeight.w700,
                                    maxline: 1,
                                    overflow: TextOverflow.ellipsis,
                                    fontstyle: FontStyle.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      builder: (_, collapsed, expanded) {
                        return Expandable(
                          collapsed: collapsed,
                          expanded: expanded,
                          theme: const ExpandableThemeData(crossFadePoint: 0),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _openingEpisode = false;
  int _heroEpisode=0;
  int? _heroSeason;
  Widget _buildUITV()=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
    Align(alignment:Alignment.centerLeft,child:Padding(
      padding:const EdgeInsets.only(bottom:6),
      child:DropdownButtonHideUnderline(child:DropdownButton<int>(
        key:const ValueKey('tv-season-dropdown'),
        focusNode:_seasonDropdownFocus,
        autofocus:true,
        focusColor:const Color(0x441a4855),
        value:(widget.seasonList?.isNotEmpty ?? false)
            ?_getCurrentSeasonIndex().clamp(0,widget.seasonList!.length-1):null,
        dropdownColor:const Color(0xff111e2c),
        icon:const Icon(Icons.keyboard_arrow_down_rounded,color:Color(0xff45d4f4),size:22),
        style:const TextStyle(fontFamily:'TvSans',fontSize:15,fontWeight:FontWeight.w700,color:Colors.white),
        borderRadius:BorderRadius.circular(8),
        menuMaxHeight:MediaQuery.sizeOf(context).height*.60,
        items:[for(var index=0;index<(widget.seasonList?.length ?? 0);index++)
          DropdownMenuItem<int>(value:index,child:Padding(
            padding:const EdgeInsets.symmetric(horizontal:10,vertical:3),
            child:Text('Season ${index+1}',maxLines:1)))],
        onChanged:(index){if(index!=null)getAllEpisode(index);},
      )))),
    Expanded(child:Consumer<EpisodeProvider>(builder:(context,provider,_) {
      if(provider.loading)return const Center(child:CircularProgressIndicator());
      final items=provider.episodeBySeasonModel.result ?? <episode.Result>[];
      return TvCatalogueGrid(presentationPage:'episodes',externalBackdrop:widget.externalBackdrop,focusNode:_episodeFocus,onExitUp:()=>_seasonDropdownFocus.requestFocus(),onExitBack:()=>Navigator.maybePop(context),items:[for(var i=0;i<items.length;i++)TvGridItem(id:'${items[i].id}',
        title:tvMeaningfulEpisodeTitle(items[i].name),episodeNumber:items[i].localEpisodeNumber ?? items[i].displayEpisodeNumber ?? i+1,image:(items[i].landscape?.isNotEmpty==true?items[i].landscape:items[i].thumbnail) ?? '',description:items[i].description ?? '',
        onPressed:() async {if(_openingEpisode)return;_openingEpisode=true;try{await openPlayer('Show',i,items);}finally{_openingEpisode=false;}})]);
    })),
  ]);

  int _getCurrentSeasonIndex() {
    final int currentSeasonIndex = (widget.seasonList != null)
        ? widget.seasonList!
            .indexWhere((s) => s.id == episodeProvider.selectedSeason)
        : -1;
    return (currentSeasonIndex != -1)
        ? currentSeasonIndex
        : (widget.seasonPos ?? 0);
  }

  /* ========= Open Player ========= */
  Future<void> openPlayer(
      String playType, int epiPos, List<episode.Result>? episodeList) async {
    await TvPreviewSession.stopAll();
    if (!mounted) return;
    if ((episodeList?.length ?? 0) > 0 && epiPos >= 0 && epiPos < episodeList!.length) {
      /* CHECK SUBSCRIPTION */
      if (playType != "Trailer") {
        bool? isPrimiumUser = await _checkSubsRentLogin(epiPos, episodeList);
        debugPrint("isPrimiumUser =============> $isPrimiumUser");
        if (!isPrimiumUser) return;
      }
      /* CHECK SUBSCRIPTION */

      int? epiID = (episodeList?[epiPos].id ?? 0);
      int? showID = (episodeList?[epiPos].showId ?? 0);
      int? vType =
          (showDetailsProvider.contentDetailModel.result?[0].videoType ?? 0);
      int? vTypeID = widget.typeId;
      int? stopTime = (episodeList?[epiPos].stopTime ?? 0);
      String? vUploadType = (episodeList?[epiPos].videoUploadType ?? "");
      String? videoThumb = tvFirstArtwork([showDetailsProvider.contentDetailModel.result?.firstOrNull?.landscape,showDetailsProvider.contentDetailModel.result?.firstOrNull?.thumbnail,episodeList?[epiPos].landscape,episodeList?[epiPos].thumbnail]);
      String? epiUrl = (episodeList?[epiPos].video320 ?? "");
      debugPrint("epiID ========> $epiID");
      debugPrint("showID =======> $showID");
      debugPrint("vType ========> $vType");
      debugPrint("vTypeID ======> $vTypeID");
      debugPrint("stopTime =====> $stopTime");
      debugPrint("vUploadType ==> $vUploadType");
      debugPrint("videoThumb ===> $videoThumb");
      debugPrint("epiUrl =======> $epiUrl");

      if (!mounted) return;
      if (epiUrl.isEmpty || epiUrl == "") {
        Utils.showSnackbar(context, "info", "episode_not_found", true);
        return;
      }

      /* Set-up Quality URLs */
      Utils.setQualityURLs(
        video320:
            (episodeProvider.episodeBySeasonModel.result?[epiPos].video320 ??
                ""),
        video480:
            (episodeProvider.episodeBySeasonModel.result?[epiPos].video480 ??
                ""),
        video720:
            (episodeProvider.episodeBySeasonModel.result?[epiPos].video720 ??
                ""),
        video1080:
            (episodeProvider.episodeBySeasonModel.result?[epiPos].video1080 ??
                ""),
      );

      final showResult = showDetailsProvider.contentDetailModel.result?[0];
      final showName = showResult?.name ?? "";
      final int currentSeasonIndex = (widget.seasonList != null)
          ? widget.seasonList!
              .indexWhere((s) => s.id == episodeProvider.selectedSeason)
          : -1;
      final int activeSeasonPos = (currentSeasonIndex != -1)
          ? currentSeasonIndex
          : (widget.seasonPos ?? 0);

      final seasonName = (showResult?.season != null &&
              showResult!.season!.isNotEmpty &&
              activeSeasonPos >= 0 &&
              activeSeasonPos < showResult.season!.length)
          ? showResult.season![activeSeasonPos].name ?? ""
          : "";
      int seasonNum = activeSeasonPos + 1;
      final RegExp regex = RegExp(r'\d+');
      final match = regex.firstMatch(seasonName);
      if (match != null) {
        seasonNum = int.tryParse(match.group(0)!) ?? seasonNum;
      }

      final currentEp = episodeList![epiPos];
      final currentEpName = currentEp.name ?? "";
      int currentEpNum = currentEp.localEpisodeNumber ?? currentEp.displayEpisodeNumber ?? epiPos+1;

      String releaseYear = "";
      final releaseDate = showResult?.releaseDate ?? "";
      if (releaseDate.isNotEmpty) {
        final parts = releaseDate.split("-");
        if (parts.isNotEmpty && parts[0].length == 4) {
          releaseYear = parts[0];
        }
      }

      final typedEpisodeList = episodeList
          .map((ep) => EpisodeItem(
                id: ep.id,
                video320: ep.video320,
                videoUrl: ep.video320,
                stopTime: ep.stopTime,
                videoUploadType: ep.videoUploadType,
                landscape: ep.landscape?.isNotEmpty==true?ep.landscape:ep.thumbnail,
                  description:ep.description,episodeNumber:ep.localEpisodeNumber ?? ep.displayEpisodeNumber ?? episodeList.indexOf(ep)+1,
                name: ep.name,
              ))
          .toList();

      final playerModel = PlayerModel(
        playType: "Show",
        videoId: epiID,
        videoType: vType,
        typeId: vTypeID ?? 0,
        otherId: showID,
        videoUrl: epiUrl,
        stopTime: stopTime,
        vUploadType: vUploadType,
        videoThumb: videoThumb ?? '',
        subvideoType: widget.subVideoType ?? 0,
        currentEpiPos: epiPos,
        episodeList: typedEpisodeList,
        videoTitle: showName,description:episodeProvider.episodeBySeasonModel.result?[epiPos].description ?? showResult?.description,titleLogo:showResult?.tvMetadata.titleLogo,
        episodeName: currentEpName,
        seasonNumber: seasonNum,
        episodeNumber: currentEpNum,
        releaseYear: releaseYear,
      );

      if (!mounted) return;
      dynamic isContinue = await Navigator.push(
        context,
        TvPlayerRoute(
          builder: (context) => PlayerVideo(playerModel: playerModel),
        ),
      );

      debugPrint("isContinue ===> $isContinue");
      if (isContinue != null && isContinue == true) {
        await getAllEpisode(_getCurrentSeasonIndex());
      }
    }
  }

  Future<bool> _checkSubsRentLogin(
      int epiPos, List<episode.Result>? episodeList) async {
    if (Constant.userID != null) {
      if ((episodeProvider.episodeBySeasonModel.result?[epiPos].isPremium ??
                  0) ==
              1 &&
          (showDetailsProvider.contentDetailModel.result?[0].isRent ?? 0) ==
              1) {
        if ((episodeProvider.episodeBySeasonModel.result?[epiPos].isBuy ?? 0) ==
                1 ||
            (showDetailsProvider.contentDetailModel.result?[0].rentBuy ?? 0) ==
                1) {
          return true;
        } else {
          dynamic isSubscribed = await Utils.openSubscription(
            context: context,
            controller: widget._controller,
          );
          if (isSubscribed != null && isSubscribed == true) {
            getAllEpisode(_getCurrentSeasonIndex());
          }
          return false;
        }
      } else if ((episodeProvider
                  .episodeBySeasonModel.result?[epiPos].isPremium ??
              0) ==
          1) {
        if ((episodeProvider.episodeBySeasonModel.result?[epiPos].isBuy ?? 0) ==
            1) {
          return true;
        } else {
          dynamic isSubscribed = await Utils.openSubscription(
            context: context,
            controller: widget._controller,
          );
          if (isSubscribed != null && isSubscribed == true) {
            getAllEpisode(_getCurrentSeasonIndex());
          }
          return false;
        }
      } else if ((showDetailsProvider.contentDetailModel.result?[0].isRent ??
              0) ==
          1) {
        if ((showDetailsProvider.contentDetailModel.result?[0].rentBuy ?? 0) ==
            1) {
          return true;
        } else {
          dynamic isRented = await Utils.paymentForRent(
            context: context,
            videoId: showDetailsProvider.contentDetailModel.result?[0].id
                    .toString() ??
                '',
            rentPrice: showDetailsProvider.contentDetailModel.result?[0].price
                    .toString() ??
                '',
            vTitle: showDetailsProvider.contentDetailModel.result?[0].name
                    .toString() ??
                '',
            typeId: showDetailsProvider.contentDetailModel.result?[0].typeId
                    .toString() ??
                '',
            vType: showDetailsProvider.contentDetailModel.result?[0].videoType
                    .toString() ??
                '',
          );
          if (isRented != null && isRented == true) {
            getAllEpisode(_getCurrentSeasonIndex());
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
  /* ========= Open Player ========= */
}


