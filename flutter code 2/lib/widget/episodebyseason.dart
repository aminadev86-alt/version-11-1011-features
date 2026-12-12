import 'dart:io';

import 'package:expandable/expandable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:responsive_grid_list/responsive_grid_list.dart';

import '../model/playermodel.dart';
import '../provider/connectivityprovider.dart';
import '../provider/videodownloadprovider.dart';
import '../shimmer/shimmerutils.dart';
import '../utils/adhelper.dart';
import '../webservice/apiservices.dart';
import '../model/contentdetailmodel.dart';
import '../model/episodebyseasonmodel.dart' as episode;
import '../provider/episodeprovider.dart';
import '../provider/showdetailsprovider.dart';
import '../services/persistent_offline_downloads.dart';
import '../utils/color.dart';
import '../utils/constant.dart';
import '../utils/dimens.dart';
import '../utils/utils.dart';
import '../utils/hive_service.dart';
import '../widget/myimage.dart';
import '../widget/mynetworkimg.dart';
import '../webwidget/web_hover_card.dart';
import '../widget/mytext.dart';

class EpisodeBySeason extends StatefulWidget {
  final int? videoId, upcomingType, typeId, seasonPos;
  final List<Season>? seasonList;
  final Result? sectionDetails;
  final String? newPage, oldPage, reqText;
  const EpisodeBySeason(
    this.videoId,
    this.upcomingType,
    this.typeId,
    this.seasonPos,
    this.seasonList,
    this.sectionDetails, {
    super.key,
    required this.newPage,
    required this.oldPage,
    required this.reqText,
  });

  @override
  State<EpisodeBySeason> createState() => _EpisodeBySeasonState();
}

class _EpisodeBySeasonState extends State<EpisodeBySeason> {
  /* Create Instance And Initilize Hive */

  late EpisodeProvider episodeProvider;
  late ShowDetailsProvider showDetailsProvider;
  late ConnectivityProvider connectivityProvider;
  late VideoDownloadProvider downloadProvider;

  Map<String, String> qualityUrlList = <String, String>{};
  String? subscriptionStatus;

  bool _downloadBoxesInitialized = false;
  bool _seasonDownloading = false;
  bool _episodeDownloadInProgress = false;
  ({int showId, int seasonId, String account, bool kids})? _seasonOffer;

  @override
  void initState() {
    super.initState();
    episodeProvider = Provider.of<EpisodeProvider>(context, listen: false);
    downloadProvider = Provider.of<VideoDownloadProvider>(
      context,
      listen: false,
    );
    connectivityProvider = Provider.of<ConnectivityProvider>(
      context,
      listen: false,
    );
    showDetailsProvider = Provider.of<ShowDetailsProvider>(
      context,
      listen: false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _initializeHiveBoxes();
      getAllEpisode();
    });
  }

  @override
  void didUpdateWidget(covariant EpisodeBySeason oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoId != widget.videoId || oldWidget.seasonPos != widget.seasonPos) {
      _seasonOffer = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) getAllEpisode();
      });
    }
  }

  Future<void> getAllEpisode() async {
    if (!mounted) return;
    printLog("seasonPos =====EpisodeBySeason=======> ${widget.seasonPos}");
    printLog("videoId =======EpisodeBySeason=======> ${widget.videoId}");
    if ((episodeProvider.currentPage ?? 0) == 0) {
      episodeProvider.setLoading(true);
    } else {
      episodeProvider.setLoadMore(true);
    }
    subscriptionStatus = await Utils.configByStatus(
      status: Constant.subscriptionStatus,
    );
    printLog('getAllEpisode subscriptionStatus ===> $subscriptionStatus');

    final showId = widget.videoId;
    final seasonId = widget.seasonList?[(widget.seasonPos ?? 0)].id ?? 0;
    try {
      await episodeProvider.getEpisodeBySeason(seasonId, showId,
        episodeProvider.belongsTo(showId, seasonId)
            ? ((episodeProvider.currentPage ?? 0) + 1) : 1);
      if (!mounted || !episodeProvider.belongsTo(widget.videoId,
          widget.seasonList?[(widget.seasonPos ?? 0)].id)) return;
      await showDetailsProvider.setEpisodeBySeason(episodeProvider.episodeList);
    } catch (error) {
      printLog('Episode identity/load rejected: ${error.runtimeType}');
      return;
    }
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  Future<void> _initializeHiveBoxes() async {
    if (kIsWeb) {
      _downloadBoxesInitialized = true;
      return;
    }
    try {
      await HiveService.instance.openDownloadBoxes();
    } catch (e) {
      printLog('EpisodeBySeason Hive init error ==> $e');
    } finally {
      _downloadBoxesInitialized = true;
      if (mounted) setState(() {});
    }
  }

  bool _canDownloadEpisode(episode.Result item) {
    if (item.isDownload != 1) return false;
    final show = showDetailsProvider.contentDetailModel.result?.firstOrNull;
    final rental = show?.isRent == 1;
    final purchasedRental = show?.rentBuy == 1;
    if (rental && !purchasedRental && item.isBuy != 1) return false;
    if (item.isPremium == 1 && item.isBuy != 1 && !purchasedRental) {
      return false;
    }
    return true;
  }

  ({int showId, int seasonId, String account, bool kids})? get _seasonKey {
    final showId = widget.videoId;
    final seasons = widget.seasonList;
    final position = widget.seasonPos;
    final account = Constant.userID;
    if (kIsWeb ||
        Constant.isTV ||
        account == null ||
        showId == null ||
        position == null ||
        seasons == null ||
        position < 0 ||
        position >= seasons.length) {
      return null;
    }
    final seasonId = seasons[position].id;
    if (seasonId == null) return null;
    return (
      showId: showId,
      seasonId: seasonId,
      account: account.toString(),
      kids: Constant.userIsKid == true,
    );
  }

  int _remainingSeasonDownloads(List<episode.Result>? items) {
    final key = _seasonKey;
    if (key == null ||
        _seasonOffer != key ||
        items == null ||
        !_downloadBoxesInitialized) {
      return 0;
    }
    final box = HiveService.instance.episodeBox;
    if (box == null || !box.isOpen || !items.every(_canDownloadEpisode))
      return 0;

    final remaining = <int>{};
    for (final item in items) {
      final id = item.id;
      if (id == null || id <= 0 || (item.video320 ?? '').isEmpty) return 0;
      remaining.add(id);
    }
    if (remaining.length < 2) return 0;

    for (final saved in box.values) {
      final file = saved.savedFile;
      if (saved.showId == key.showId &&
          saved.sessionId == key.seasonId &&
          remaining.contains(saved.id) &&
          file != null &&
          File(file).existsSync()) {
        remaining.remove(saved.id);
        if (remaining.length < 2) return 0;
      }
    }
    return remaining.length;
  }

  Future<void> _downloadLoadedEpisodes() async {
    if (!mounted ||
        _seasonDownloading ||
        _episodeDownloadInProgress ||
        downloadProvider.loading ||
        !connectivityProvider.isOnline)
      return;
    final items = episodeProvider.episodeList;
    final seasonPos = widget.seasonPos;
    if (items == null ||
        seasonPos == null ||
        _remainingSeasonDownloads(items) < 2) {
      return;
    }
    setState(() => _seasonDownloading = true);
    try {
      await PersistentOfflineDownloads.instance.requestProgressNotifications();
      if (!mounted) return;
      await prepareSeasonSequentialDownload(
        context,
        contentDetails: widget.sectionDetails,
        seasonPos: seasonPos,
        episodes: List<episode.Result>.of(items),
      );
    } catch (error) {
      if (mounted) {
        Utils.showSnackbar(context, 'fail', 'download_failed', true);
      }
      printLog('Sequential season download stopped: $error');
    } finally {
      if (mounted) setState(() => _seasonDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<EpisodeProvider>();
    final seasons = widget.seasonList;
    final position = widget.seasonPos ?? 0;
    if (widget.sectionDetails?.id != widget.videoId || seasons == null ||
        position < 0 || position >= seasons.length ||
        !provider.belongsTo(widget.videoId, seasons[position].id)) {
      return const SizedBox.shrink();
    }
    if (episodeProvider.loading && !episodeProvider.loadMore) {
      return ShimmerUtils.buildEpisodeShimmer(context, 5);
    }
    final episodeView = Constant.isTV ? _buildTVUI() : _buildWebUI();
    final remaining = _remainingSeasonDownloads(episodeProvider.episodeList);

    return Column(
      children: [
        if (_seasonDownloading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Downloading episodes…'),
          )
        else if (remaining >= 2)
          Selector<VideoDownloadProvider, bool>(
            selector: (_, provider) => provider.loading,
            builder: (context, loading, _) => TextButton.icon(
              onPressed: loading || _episodeDownloadInProgress
                  ? null
                  : _downloadLoadedEpisodes,
              icon: const Icon(Icons.download_outlined),
              label: Text('Download $remaining episodes'),
            ),
          ),
        KeyedSubtree(key: const ValueKey('episode-list'), child: episodeView),
      ],
    );
  }

  Widget buildOtherUI() {
    return ResponsiveGridList(
      minItemWidth: 60,
      verticalGridSpacing: 8,
      horizontalGridSpacing: 8,
      minItemsPerRow: 1,
      maxItemsPerRow: (kIsWeb && MediaQuery.of(context).size.width > 720)
          ? 2
          : 1,
      listViewBuilderOptions: ListViewBuilderOptions(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
      ),
      children: List.generate((episodeProvider.episodeList?.length ?? 0), (
        position,
      ) {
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
                              InkWell(
                                borderRadius: BorderRadius.circular(16),
                                focusColor: white.withValues(alpha: 0.5),
                                onTap: () async {
                                  printLog("===> position $position");
                                  openPlayer(
                                    "Show",
                                    position,
                                    episodeProvider.episodeList,
                                  );
                                },
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.all(2.0),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: MyImage(
                                      fit: BoxFit.cover,
                                      height: 32,
                                      width: 32,
                                      imagePath: "play.png",
                                    ),
                                  ),
                                ),
                              ),
                              (episodeProvider
                                              .episodeList?[position]
                                              .videoDuration !=
                                          null &&
                                      (episodeProvider
                                                  .episodeList?[position]
                                                  .stopTime ??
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
                                                  .episodeList?[position]
                                                  .videoDuration ??
                                              0,
                                          episodeProvider
                                                  .episodeList?[position]
                                                  .stopTime ??
                                              0,
                                        ),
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
                                  color: titleTextColor,
                                  text:
                                      episodeProvider
                                          .episodeList?[position]
                                          .name ??
                                      "-",
                                  textalign: TextAlign.start,
                                  fontstyle: FontStyle.normal,
                                  fontsizeNormal: 14,
                                  fontsizeWeb: 14,
                                  maxline: 2,
                                  overflow: TextOverflow.ellipsis,
                                  fontweight: FontWeight.w600,
                                ),
                                const SizedBox(height: 5),
                                MyText(
                                  color: descTextColor,
                                  text:
                                      episodeProvider
                                          .episodeList?[position]
                                          .description ??
                                      "",
                                  textalign: TextAlign.start,
                                  fontsizeNormal: 12,
                                  fontsizeWeb: 12,
                                  multilanguage: false,
                                  fontweight: FontWeight.w400,
                                  maxline: 2,
                                  overflow: TextOverflow.ellipsis,
                                  fontstyle: FontStyle.normal,
                                ),
                                const SizedBox(height: 5),
                                MyText(
                                  color: colorPrimary,
                                  text:
                                      ((episodeProvider
                                                  .episodeList?[position]
                                                  .videoDuration ??
                                              0) >
                                          0)
                                      ? Utils.convertToColonText(
                                          episodeProvider
                                                  .episodeList?[position]
                                                  .videoDuration ??
                                              0,
                                        )
                                      : "-",
                                  textalign: TextAlign.start,
                                  fontsizeNormal: 11,
                                  fontsizeWeb: 12,
                                  fontweight: FontWeight.w600,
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
                          fit: BoxFit.cover,
                          height: Dimens.epiPoster,
                          width: MediaQuery.of(context).size.width,
                          imageUrl:
                              (episodeProvider
                                  .episodeList?[position]
                                  .landscape ??
                              ""),
                        ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(15, 15, 15, 8),
                          child: MyText(
                            color: titleTextColor,
                            text:
                                episodeProvider.episodeList?[position].name ??
                                "",
                            textalign: TextAlign.start,
                            fontstyle: FontStyle.normal,
                            fontsizeNormal: 14,
                            fontsizeWeb: 14,
                            maxline: 2,
                            overflow: TextOverflow.ellipsis,
                            fontweight: FontWeight.w600,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
                          child: MyText(
                            color: descTextColor,
                            text:
                                episodeProvider
                                    .episodeList?[position]
                                    .description ??
                                "",
                            textalign: TextAlign.start,
                            fontstyle: FontStyle.normal,
                            fontsizeNormal: 12,
                            fontsizeWeb: 12,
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
                                color: descTextColor,
                                text:
                                    ((episodeProvider
                                                .episodeList?[position]
                                                .videoDuration ??
                                            0) >
                                        0)
                                    ? Utils.convertTimeToText(
                                        episodeProvider
                                                .episodeList?[position]
                                                .videoDuration ??
                                            0,
                                      )
                                    : "-",
                                textalign: TextAlign.start,
                                fontsizeNormal: 12,
                                fontsizeWeb: 14,
                                fontweight: FontWeight.w600,
                                maxline: 1,
                                overflow: TextOverflow.ellipsis,
                                fontstyle: FontStyle.normal,
                              ),
                              if ((episodeProvider
                                          .episodeList?[position]
                                          .isPremium ??
                                      0) ==
                                  1)
                                Container(
                                  margin: const EdgeInsets.only(left: 10),
                                  child: MyText(
                                    color: colorPrimary,
                                    text: "primetag",
                                    textalign: TextAlign.start,
                                    fontsizeNormal: 12,
                                    fontsizeWeb: 14,
                                    multilanguage: true,
                                    fontweight: FontWeight.w600,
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
      }),
    );
  }

  Widget _buildTVUI() {
    return SizedBox(
      width: MediaQuery.of(context).size.width,
      height: Dimens.heightLand,
      child: ListView.separated(
        itemCount: episodeProvider.episodeList?.length ?? 0,
        shrinkWrap: true,
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        separatorBuilder: (context, position) => const SizedBox(width: 5),
        itemBuilder: (BuildContext context, int position) {
          return kIsWeb
              ? WebHoverCard(
                  cardW: Dimens.isBigScreen(context)
                      ? Dimens.widthLandWeb
                      : Dimens.widthLand,
                  cardH: Dimens.isBigScreen(context)
                      ? Dimens.heightLandWeb
                      : Dimens.heightLand,
                  borderRadius: 4,
                  imageUrl:
                      episodeProvider.episodeList?[position].landscape ?? "",
                  onTap: () {
                    printLog("===> position $position");
                    openPlayer("Show", position, episodeProvider.episodeList);
                  },
                )
              : InkWell(
                  borderRadius: BorderRadius.circular(4),
                  focusColor: white,
                  onTap: () {
                    printLog("===> position $position");
                    openPlayer("Show", position, episodeProvider.episodeList);
                  },
                  child: Container(
                    width: Dimens.widthLand,
                    height: Dimens.heightLand,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(2.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      clipBehavior: Clip.antiAliasWithSaveLayer,
                      child: MyNetworkImage(
                        imageUrl:
                            episodeProvider.episodeList?[position].landscape ??
                            "",
                        fit: BoxFit.cover,
                        height: MediaQuery.of(context).size.height,
                        width: MediaQuery.of(context).size.width,
                      ),
                    ),
                  ),
                );
        },
      ),
    );
  }

  Widget _buildWebUI() {
    return Column(
      children: [
        Stack(
          children: [
            Consumer<EpisodeProvider>(
              builder: (context, episodeProvider, child) {
                return AlignedGridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 1,
                  crossAxisSpacing: 0,
                  mainAxisSpacing: 15,
                  padding: const EdgeInsets.only(left: 0, right: 0),
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: episodeProvider.episodeList?.length ?? 0,
                  itemBuilder: (BuildContext context, int position) {
                    final description = episodeProvider.episodeList?[position].description?.trim() ?? '';
                    return InkWell(
                      borderRadius: BorderRadius.circular(4),
                      focusColor: white,
                      onTap: () {
                        printLog("position ===> $position");
                        openPlayer(
                          "Show",
                          position,
                          episodeProvider.episodeList,
                        );
                      },
                      child: Container(
                        width: MediaQuery.of(context).size.width,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(2.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Container(
                              margin: const EdgeInsets.only(top: 5),
                              child: Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      kIsWeb
                                          ? Dimens.cardRadiusMedium
                                          : Dimens.cardRadius,
                                    ),
                                    clipBehavior: Clip.antiAliasWithSaveLayer,
                                    child: MyNetworkImage(
                                      imageUrl:
                                          (episodeProvider
                                              .episodeList?[position]
                                              .landscape ??
                                          ""),
                                      fit: BoxFit.cover,
                                      height: Dimens.isBigScreen(context)
                                          ? Dimens.heightEpiLandWeb
                                          : Dimens.heightEpiLand,
                                      width: Dimens.isBigScreen(context)
                                          ? Dimens.widthEpiLandWeb
                                          : Dimens.widthEpiLand,
                                    ),
                                  ),
                                  Positioned(
                                    left: 8,
                                    bottom: kIsWeb ? 13 : 8,
                                    child: MyImage(
                                      width: kIsWeb ? 15 : 13,
                                      height: kIsWeb ? 15 : 13,
                                      imagePath: "ic_play.png",
                                      color: white,
                                    ),
                                  ),
                                  if ((episodeProvider
                                                  .episodeList?[position]
                                                  .stopTime ??
                                              0) >
                                          0 &&
                                      episodeProvider
                                              .episodeList?[position]
                                              .videoDuration !=
                                          null)
                                    Positioned(
                                      left: 2,
                                      right: 2,
                                      bottom: 2,
                                      child: Container(
                                        height: 3,
                                        constraints: const BoxConstraints(
                                          minWidth: 0,
                                        ),
                                        child: LinearPercentIndicator(
                                          padding: const EdgeInsets.all(0),
                                          barRadius: const Radius.circular(2),
                                          lineHeight: 3,
                                          percent: Utils.getPercentage(
                                            episodeProvider
                                                    .episodeList?[position]
                                                    .videoDuration ??
                                                0,
                                            episodeProvider
                                                    .episodeList?[position]
                                                    .stopTime ??
                                                0,
                                          ),
                                          backgroundColor: descTextColor,
                                          progressColor: colorPrimary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MyText(
                                    color: titleTextColor,
                                    text:
                                        episodeProvider
                                            .episodeList?[position]
                                            .name ??
                                        "",
                                    fontweight: FontWeight.w500,
                                    fontsizeNormal: 14,
                                    fontsizeWeb: 18,
                                    maxline: 2,
                                    textalign: TextAlign.start,
                                    fontstyle: FontStyle.normal,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Container(
                                    margin: const EdgeInsets.only(top: 8),
                                    child: Row(
                                      children: [
                                        MyText(
                                          color: descTextColor,
                                          text:
                                              ((episodeProvider
                                                          .episodeList?[position]
                                                          .videoDuration ??
                                                      0) >
                                                  0)
                                              ? Utils.convertInMin(
                                                  episodeProvider
                                                          .episodeList?[position]
                                                          .videoDuration ??
                                                      0,
                                                )
                                              : "-",
                                          textalign: TextAlign.start,
                                          fontsizeNormal: 12,
                                          fontsizeWeb: 14,
                                          fontweight: FontWeight.w600,
                                          maxline: 1,
                                          overflow: TextOverflow.ellipsis,
                                          fontstyle: FontStyle.normal,
                                        ),
                                        if ((episodeProvider
                                                    .episodeList?[position]
                                                    .isPremium ??
                                                0) ==
                                            1)
                                          Container(
                                            margin: const EdgeInsets.only(
                                              left: 10,
                                            ),
                                            child: MyText(
                                              color: colorPrimary,
                                              text: "primetag",
                                              textalign: TextAlign.start,
                                              multilanguage: true,
                                              fontsizeNormal: 10,
                                              fontsizeWeb: 14,
                                              fontweight: FontWeight.w600,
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
                            ),
                            _buildDownloadWithSubCheck(epiPos: position),
                              ],
                            ),
                            if (description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8, bottom: 2),
                                child: Text(
                                  description,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: descTextColor,
                                    fontSize: 13, height: 1.4),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            Positioned(
              bottom: 0,
              child: Consumer<EpisodeProvider>(
                builder: (context, episodeProvider, child) {
                  if (episodeProvider.isMorePage == false ||
                      episodeProvider.loadMore) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    alignment: Alignment.center,
                    height: (kIsWeb && MediaQuery.of(context).size.width > 1000)
                        ? Dimens.heightEpiLandWeb
                        : Dimens.heightLand,
                    width: (kIsWeb && MediaQuery.of(context).size.width > 1000)
                        ? (MediaQuery.of(context).size.width * 0.7)
                        : MediaQuery.of(context).size.width,
                    padding: const EdgeInsets.all(0),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          appBgColor.withValues(alpha: 0.1),
                          appBgColor.withValues(alpha: 0.3),
                          appBgColor.withValues(alpha: 0.7),
                          appBgColor.withValues(alpha: 0.9),
                          appBgColor,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(0),
                      shape: BoxShape.rectangle,
                    ),
                    child: FittedBox(
                      child: InkWell(
                        onTap: () async {
                          getAllEpisode();
                        },
                        child: Container(
                          alignment: Alignment.center,
                          decoration: Utils.setBackground(secondaryBgColor, 30),
                          padding: const EdgeInsets.fromLTRB(15, 10, 15, 10),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              MyImage(
                                height: 15,
                                width: 15,
                                imagePath: 'ic_down.png',
                                color: defaultIconColor,
                              ),
                              const SizedBox(width: 10),
                              MyText(
                                color: descTextColor,
                                multilanguage: true,
                                text: "view_more",
                                fontstyle: FontStyle.normal,
                                maxline: 1,
                                fontsizeNormal: 14,
                                fontsizeWeb: 16,
                                fontweight: FontWeight.w400,
                                overflow: TextOverflow.ellipsis,
                                textalign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        /* Pagination loader */
        Consumer<EpisodeProvider>(
          builder: (context, episodeProvider, child) {
            if (episodeProvider.loadMore) {
              return ShimmerUtils.buildEpisodeShimmer(context, 1);
            } else {
              return const SizedBox.shrink();
            }
          },
        ),
      ],
    );
  }

  /* ========= Download ========= */
  Widget _buildDownloadWithSubCheck({required int epiPos}) {
    if (kIsWeb) {
      return const SizedBox.shrink();
    }
    if ((episodeProvider.episodeList?[epiPos].isDownload ?? 0) == 0) {
      return const SizedBox.shrink();
    }
    if ((episodeProvider.episodeList?[epiPos].isPremium ?? 0) == 1 &&
        (showDetailsProvider.contentDetailModel.result?[0].isRent ?? 0) == 1) {
      if ((episodeProvider.episodeList?[epiPos].isBuy ?? 0) == 1 ||
          (showDetailsProvider.contentDetailModel.result?[0].rentBuy ?? 0) ==
              1) {
        return _buildDownloadBtn(position: epiPos);
      } else {
        return const SizedBox.shrink();
      }
    } else if ((episodeProvider.episodeList?[epiPos].isPremium ?? 0) == 1) {
      if ((episodeProvider.episodeList?[epiPos].isBuy ?? 0) == 1) {
        return _buildDownloadBtn(position: epiPos);
      } else {
        return const SizedBox.shrink();
      }
    } else if ((showDetailsProvider.contentDetailModel.result?[0].isRent ??
            0) ==
        1) {
      if ((showDetailsProvider.contentDetailModel.result?[0].rentBuy ?? 0) ==
          1) {
        return _buildDownloadBtn(position: epiPos);
      } else {
        return const SizedBox.shrink();
      }
    } else {
      return _buildDownloadBtn(position: epiPos);
    }
  }

  Widget _buildDownloadBtn({required int position}) {
    final item = episodeProvider.episodeList?[position];
    final episodeId = item?.id;
    if (!_downloadBoxesInitialized ||
        episodeId == null ||
        (item?.videoUploadType != "server_video" &&
            item?.videoUploadType != "external") ||
        (item?.videoExtension ?? "").isEmpty) {
      return const SizedBox.shrink();
    }

    return Consumer<VideoDownloadProvider>(
      builder: (context, downloads, child) {
        final episodeBox = HiveService.instance.episodeBox;
        final saved = episodeBox != null && episodeBox.isOpen &&
            episodeBox.values.any((entry) =>
                entry.id == episodeId &&
                entry.showId == widget.videoId &&
                entry.isDownloaded == 1 &&
                (entry.savedFile?.isNotEmpty ?? false) &&
                File(entry.savedFile!).existsSync());
        if (saved) {
          return const SizedBox(
            width: 56,
            height: 48,
            child: Icon(Icons.download_done, semanticLabel: 'Saved offline'),
          );
        }
        if (downloads.isActiveDownload(episodeId, isEpisode: true)) {
          final progress = downloads.progressForItem(episodeId);
          return SizedBox(
            width: 56,
            height: 48,
            child: Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  value: progress == null ? null : progress / 100,
                  strokeWidth: 2,
                  semanticsLabel: 'Episode download progress',
                ),
              ),
            ),
          );
        }

        return Container(
          alignment: Alignment.center,
          width: 48,
          height: 48,
          margin: const EdgeInsets.only(left: 8),
          child: InkWell(
            borderRadius: BorderRadius.circular(5),
            focusColor: gray.withValues(alpha: 0.5),
            onTap: _seasonDownloading || _episodeDownloadInProgress ? null : () async {
              if (Constant.userID == null) {
                await Utils.openLogin(context: context, newPage: "");
                return;
              }
              if (downloads.loading || downloads.itemId != null) {
                Utils.showSnackbar(context, "info", "please_wait", true);
                return;
              }
              await _checkAndDownload(position: position);
            },
            child: Center(
              child: MyImage(
                width: Dimens.featureIconSize,
                height: Dimens.featureIconSize,
                color: defaultIconColor,
                imagePath: "ic_download.png",
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _checkAndDownload({required int position}) async {
    if (_episodeDownloadInProgress || _seasonDownloading) return;
    WidgetsFlutterBinding.ensureInitialized();
    if (!connectivityProvider.isOnline) {
      Utils.showSnackbar(context, "fail", "no_internet", true);
      return;
    }
    if ((episodeProvider.episodeList?[position].video320 ?? "").isNotEmpty) {
      if (!mounted) return;
      final offer = _seasonKey;
      if (offer != null) {
        setState(() {
          _seasonOffer = offer;
          _episodeDownloadInProgress = true;
        });
      }
      try {
        await PersistentOfflineDownloads.instance.requestProgressNotifications();
        if (!mounted) return;
        await prepareShowDownload(
          context,
          contentDetails: widget.sectionDetails,
          seasonPos: widget.seasonPos ?? showDetailsProvider.seasonPos,
          episodePos: position,
          episodeDetails: episodeProvider.episodeList?[position],
        );
      } catch (error) {
        printLog("Episode download setup failed: ${error.runtimeType}");
        if (mounted) Utils.showSnackbar(context, "fail", "download_failed", true);
      } finally {
        if (mounted && offer != null) {
          setState(() => _episodeDownloadInProgress = false);
        }
      }
    } else {
      if (!mounted) return;
      Utils.showSnackbar(context, "fail", "invalid_url", true);
    }
  }

  /* ========= Download ========= */

  /* ========= Open Player ========= */
  Future<void> openPlayer(
    String playType,
    int epiPos,
    List<episode.Result>? episodeList,
  ) async {
    if ((episodeList?.length ?? 0) > 0) {
      /* CHECK SUBSCRIPTION */
      if (playType != "Trailer") {
        bool? isPrimiumUser = await Utils.checkSubsRentLogin(
          context: context,
          isPremium: episodeProvider.episodeList?[epiPos].isPremium ?? 0,
          isBuy: episodeProvider.episodeList?[epiPos].isBuy ?? 0,
          isRent: showDetailsProvider.contentDetailModel.result?[0].isRent ?? 0,
          rentBuy:
              showDetailsProvider.contentDetailModel.result?[0].rentBuy ?? 0,
          producerId:
              (showDetailsProvider.contentDetailModel.result?[0].producerId ??
                      0)
                  .toString(),
          videoId: (showDetailsProvider.contentDetailModel.result?[0].id ?? 0)
              .toString(),
          rentPrice:
              (showDetailsProvider.contentDetailModel.result?[0].price ?? 0)
                  .toString(),
          vTitle: (showDetailsProvider.contentDetailModel.result?[0].name ?? 0)
              .toString(),
          typeId:
              (showDetailsProvider.contentDetailModel.result?[0].typeId ?? 0)
                  .toString(),
          vType:
              (showDetailsProvider.contentDetailModel.result?[0].videoType ?? 0)
                  .toString(),
          subVideoType:
              (showDetailsProvider.contentDetailModel.result?[0].subVideoType ??
                      0)
                  .toString(),
          rentProductId: (kIsWeb)
              ? (showDetailsProvider.contentDetailModel.result?[0].webPriceId
                        .toString() ??
                    '')
              : (Platform.isIOS
                    ? (showDetailsProvider
                              .contentDetailModel
                              .result?[0]
                              .iosProductPackage
                              .toString() ??
                          '')
                    : (showDetailsProvider
                              .contentDetailModel
                              .result?[0]
                              .androidProductPackage
                              .toString() ??
                          '')),
          newPage: widget.newPage ?? "",
          oldPage: widget.oldPage ?? "",
          reqText: widget.reqText ?? "",
        );
        printLog("isPrimiumUser =============> $isPrimiumUser");
        if (!isPrimiumUser) return;
      }
      /* CHECK SUBSCRIPTION */

      int? epiID = (episodeList?[epiPos].id ?? 0);
      int? showID = (episodeList?[epiPos].showId ?? 0);
      int? vType =
          (showDetailsProvider.contentDetailModel.result?[0].videoType ?? 0);
      int? vSubType =
          (showDetailsProvider.contentDetailModel.result?[0].subVideoType ?? 0);
      int? vTypeID = widget.typeId;
      int? stopTime = (episodeList?[epiPos].stopTime ?? 0);
      String? vUploadType = (episodeList?[epiPos].videoUploadType ?? "");
      String? videoThumb = (episodeList?[epiPos].landscape ?? "");
      String? epiUrl = (episodeList?[epiPos].video320 ?? "");
      printLog("epiID ========> $epiID");
      printLog("showID =======> $showID");
      printLog("vType ========> $vType");
      printLog("vSubType =====> $vSubType");
      printLog("vTypeID ======> $vTypeID");
      printLog("stopTime =====> $stopTime");
      printLog("vUploadType ==> $vUploadType");
      printLog("videoThumb ===> $videoThumb");
      printLog("epiUrl =======> $epiUrl");

      if (!mounted) return;
      if (epiUrl.isEmpty || epiUrl == "") {
        Utils.showSnackbar(context, "info", "episode_not_found", true);
        return;
      }

      /* Set-up Quality URLs */
      Utils.setQualityURLs(
        video320: (episodeProvider.episodeList?[epiPos].video320 ?? ""),
        video480: (episodeProvider.episodeList?[epiPos].video480 ?? ""),
        video720: (episodeProvider.episodeList?[epiPos].video720 ?? ""),
        video1080: (episodeProvider.episodeList?[epiPos].video1080 ?? ""),
      );

      /* VdoCipher OTP */
      dynamic vdocipherDetails;
      if (vUploadType == Constant.vdocipherPlayType && playType != "Trailer") {
        vdocipherDetails = await Utils.getVdoCipherOTP(
          context: context,
          videoId: epiUrl,
        );
        printLog(
          "openPlayer vdocipherDetails ======> ${vdocipherDetails?.result?.otp}",
        );
      }
      /* VdoCipher OTP */

      PlayerModel playerModel = PlayerModel(
        playType: "Show",
        isLive: false,
        videoId: showID,
        videoTitle:
            showDetailsProvider.contentDetailModel.result?[0].name ?? "",
        videoType: vType,
        subVideoType: vSubType,
        typeId: vTypeID,
        episodeId: epiID,
        videoUrl: epiUrl,
        cipherMediaDetails:
            (vdocipherDetails != null && vdocipherDetails.result != null)
            ? (vdocipherDetails.result)
            : null,
        trailerUrl:
            showDetailsProvider.contentDetailModel.result?[0].trailerUrl ?? "",
        uploadType: vUploadType,
        videoThumb: videoThumb,
        stopTime: stopTime,
        isPremium: episodeProvider.episodeList?[epiPos].isPremium ?? 0,
        isBuy: episodeProvider.episodeList?[epiPos].isBuy ?? 0,
        isRent: showDetailsProvider.contentDetailModel.result?[0].isRent ?? 0,
        rentBuy: showDetailsProvider.contentDetailModel.result?[0].rentBuy ?? 0,
        securityKey: "",
        securityIVKey: null,
        currentEpiPos: epiPos,
        episodeList: episodeList,
      );

      if (!mounted) return;
      AdHelper.checkAndShowAds(
        context: context,
        buttonKey: "",
        adType: Constant.interstialAdType,
        alwaysShowAd: false,
        showOnByClick: true,
        onAdComplete: () async {
          dynamic isContinue = await Utils.openPlayer(
            context: context,
            playerModel: playerModel,
          );

          printLog("isContinue ===> $isContinue");
          if (isContinue != null && isContinue == true) {
            await getAllEpisode();
          }
        },
      );
    }
  }

  /* ========= Open Player ========= */
}
