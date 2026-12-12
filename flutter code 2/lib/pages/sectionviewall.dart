import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../pages/contentbyid.dart';
import '../provider/sectionviewallprovider.dart';
import '../provider/videobyidprovider.dart';
import '../routes/routes_constant.dart';
import '../shimmer/shimmerutils.dart';
import '../utils/adhelper.dart';
import '../utils/constant.dart';
import '../utils/dimens.dart';
import '../utils/loadingoverlay.dart';
import '../utils/utils.dart';
import '../widget/nodata.dart';
import '../utils/color.dart';
import '../widget/mynetworkimg.dart';

class SectionViewAll extends StatefulWidget {
  final int sectionId, videoType;
  final String appBarTitle, screenLayout;
  const SectionViewAll({
    required this.appBarTitle,
    required this.screenLayout,
    required this.sectionId,
    required this.videoType,
    super.key,
  });

  @override
  State<SectionViewAll> createState() => SectionViewAllState();
}

class SectionViewAllState extends State<SectionViewAll> {
  Timer? _timer;
  late SectionViewAllProvider sectionViewAllProvider;
  final _scrollController = ScrollController();

  Future<void> _nestedScrollListener() async {
    if (!_scrollController.hasClients) return;
    if (_scrollController.offset >=
            _scrollController.position.maxScrollExtent &&
        !_scrollController.position.outOfRange &&
        (sectionViewAllProvider.isMorePage ?? false)) {
      sectionViewAllProvider.setLoadMore(true);
      _fetchSectionDetails(sectionViewAllProvider.currentPage ?? 0);
    }
  }

  Future<void> _fetchSectionDetails(int? nextPage) async {
    printLog("_fetchSectionDetails nextPage  ========> $nextPage");
    printLog(
      "_fetchSectionDetails isMorePage  ======> ${sectionViewAllProvider.isMorePage}",
    );
    printLog(
      "_fetchSectionDetails currentPage ======> ${sectionViewAllProvider.currentPage}",
    );
    printLog(
      "_fetchSectionDetails totalPage   ======> ${sectionViewAllProvider.totalPage}",
    );

    await sectionViewAllProvider.getSectionDetails(
      widget.sectionId,
      (nextPage ?? 0) + 1,
    );
    printLog(
      "sectionDetailsList length ==> ${sectionViewAllProvider.sectionDetailList?.length}",
    );
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    if (!widget.screenLayout.contains("index")) {
      _scrollController.addListener(_nestedScrollListener);
    }
    sectionViewAllProvider = Provider.of<SectionViewAllProvider>(
      context,
      listen: false,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getData();
    });
  }

  Future<void> _getData() async {
    // Always load the first page
    await _fetchSectionDetails(0);

    final isAutoLoadType =
        (widget.videoType == Constant.genresType ||
        widget.videoType == Constant.languageType ||
        widget.videoType == Constant.channelType);

    if (isAutoLoadType) {
      _timer = Timer.periodic(const Duration(milliseconds: 400), (timer) async {
        if (sectionViewAllProvider.isMorePage == true) {
          if (!sectionViewAllProvider.loading) {
            sectionViewAllProvider.setLoadMore(true);
            await _fetchSectionDetails(sectionViewAllProvider.currentPage ?? 0);
          }
        } else {
          printLog("======== CANCELLED ========");
          timer.cancel();
        }
      });
    } else if (!widget.screenLayout.contains("index")) {
      Future.delayed(const Duration(milliseconds: 400)).then((value) async {
        if (sectionViewAllProvider.isMorePage == true) {
          sectionViewAllProvider.setLoadMore(true);
          await _fetchSectionDetails(sectionViewAllProvider.currentPage ?? 0);
        }
      });
    }
  }

  @override
  void dispose() {
    sectionViewAllProvider.clearProvider();
    _timer?.cancel();
    LoadingOverlay().hide();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBgColor,
      appBar: Utils.myAppBarWithBack(context, widget.appBarTitle, false),
      bottomNavigationBar: SmartBannerAd(isSpacing: true, bottomSpace: 10),
      body: SafeArea(child: _buildPage()),
    );
  }

  Widget _buildPage() {
    if (sectionViewAllProvider.loading && !sectionViewAllProvider.loadMore) {
      if (widget.videoType == Constant.genresType ||
          widget.videoType == Constant.languageType) {
        return SingleChildScrollView(
          child: ShimmerUtils.responsiveGrid2(
            context,
            Dimens.heightGen,
            Dimens.widthGen,
            3,
            3,
            3,
            25,
          ),
        );
      } else if (widget.videoType == Constant.channelType) {
        return SingleChildScrollView(
          child: ShimmerUtils.responsiveGrid2(
            context,
            Dimens.heightChannel,
            Dimens.widthChannel,
            3,
            3,
            3,
            25,
          ),
        );
      } else {
        return SingleChildScrollView(
          child: ShimmerUtils.responsiveGrid2(
            context,
            Dimens.heightPortOther,
            Dimens.widthPortOther,
            3,
            3,
            3,
            12,
          ),
        );
      }
    }
    if (sectionViewAllProvider.sectionDetailList != null &&
        (sectionViewAllProvider.sectionDetailList?.length ?? 0) > 0) {
      return RefreshIndicator(
        backgroundColor: white,
        color: complimentryColor,
        displacement: 80,
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 1500)).then((
            value,
          ) {
            sectionViewAllProvider.setLoading(true);
            Future.delayed(Duration.zero).then((value) {
              if (!mounted) return;
              setState(() {});
            });
            _getData();
          });
        },
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 15),
              sliver: (() {
                if (widget.videoType == Constant.genresType) {
                  return _buildGenres();
                } else if (widget.videoType == Constant.languageType) {
                  return _buildLanguage();
                } else if (widget.videoType == Constant.channelType) {
                  return _buildChannelItem();
                } else {
                  return _buildVideoItem();
                }
              })(),
            ),

            /* Pagination loader */
            SliverToBoxAdapter(
              child: Consumer<SectionViewAllProvider>(
                builder: (context, sectionViewAllProvider, child) {
                  if (sectionViewAllProvider.loadMore) {
                    return Container(
                      height: 80,
                      padding: const EdgeInsets.all(20),
                      alignment: Alignment.center,
                      child: Utils.pageLoader(),
                    );
                  } else {
                    return const SizedBox.shrink();
                  }
                },
              ),
            ),
          ],
        ),
      );
    } else {
      return NoData(
        title: (widget.videoType == Constant.genresType)
            ? 'no_category_title'
            : ((widget.videoType == Constant.languageType)
                  ? 'no_language_title'
                  : ((widget.videoType == Constant.channelType)
                        ? 'no_channel_title'
                        : 'no_data')),
        subTitle: (widget.videoType == Constant.genresType)
            ? 'no_category_desc'
            : ((widget.videoType == Constant.languageType)
                  ? 'no_language_desc'
                  : ((widget.videoType == Constant.channelType)
                        ? 'no_channel_desc'
                        : 'no_video_show')),
      );
    }
  }

  Widget _buildVideoItem() {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 3,
        mainAxisSpacing: 3,
        childAspectRatio: Dimens.widthPortOther / Dimens.heightPortOther,
      ),
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int position) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(Dimens.cardRadiusSmall),
            child: InkWell(
              onTap: () {
                printLog("Clicked on position ==> $position");
                Utils.openDetails(
                  context: context,
                  videoId: sectionViewAllProvider.sectionDetailList?[position].id ?? 0,
                  subVideoType: sectionViewAllProvider.sectionDetailList?[position].subVideoType ?? 0,
                  videoType: sectionViewAllProvider.sectionDetailList?[position].videoType ?? 0,
                  typeId: sectionViewAllProvider.sectionDetailList?[position].typeId ?? 0,
                  newPage: ((sectionViewAllProvider.sectionDetailList?[position].subVideoType ?? 0) == 2 ||
                          (sectionViewAllProvider.sectionDetailList?[position].videoType ?? 0) == 2)
                      ? RoutesConstant.contentDetailsPage
                      : RoutesConstant.contentDetailsPage,
                  oldPage: "",
                  reqText: "",
                );
              },
              child: Container(
                width: Dimens.widthPortOther,
                height: Dimens.heightPortOther,
                alignment: Alignment.center,
                child: Stack(
                  alignment: AlignmentDirectional.topStart,
                  children: [
                    Container(
                      alignment: Alignment.center,
                      child: MyNetworkImage(
                        imageUrl: sectionViewAllProvider.sectionDetailList?[position].thumbnail.toString() ?? "",
                        fit: BoxFit.cover,
                        height: Dimens.heightPortOther,
                        width: Dimens.widthPortOther,
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 0,
                      child: Utils.buildVJTAG(
                        context: context,
                        languageId: sectionViewAllProvider.sectionDetailList?[position].languageId,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
        childCount: sectionViewAllProvider.sectionDetailList?.length ?? 0,
      ),
    );
  }

  Widget _buildChannelItem() {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 7,
        mainAxisSpacing: 7,
        childAspectRatio: Dimens.widthChannel / Dimens.heightChannel,
      ),
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int position) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(Dimens.cardRadiusMedium),
            clipBehavior: Clip.antiAliasWithSaveLayer,
            child: InkWell(
              borderRadius: BorderRadius.circular(Dimens.cardRadiusMedium),
              focusColor: white,
              onTap: () async {
                printLog("Clicked on position ==> $position");
                final videoByIDProvider = Provider.of<VideoByIDProvider>(context, listen: false);
                videoByIDProvider.setLoading(true);
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) {
                      return ContentByID(
                        sectionViewAllProvider.sectionDetailList?[position].id ?? 0,
                        sectionViewAllProvider.sectionDetailList?[position].name ?? "",
                        "ByChannel",
                      );
                    },
                  ),
                );
              },
              child: Container(
                height: Dimens.heightChannel,
                alignment: Alignment.center,
                decoration: Utils.setBackground(transparent, Dimens.cardRadiusMedium),
                constraints: const BoxConstraints(minWidth: 80),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Dimens.cardRadiusMedium),
                  clipBehavior: Clip.antiAliasWithSaveLayer,
                  child: MyNetworkImage(
                    imageUrl: sectionViewAllProvider.sectionDetailList?[position].landscapeImg.toString() ?? "",
                    fit: BoxFit.fill,
                    width: Dimens.widthChannel,
                  ),
                ),
              ),
            ),
          );
        },
        childCount: sectionViewAllProvider.sectionDetailList?.length ?? 0,
      ),
    );
  }

  Widget _buildLanguage() {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 13,
        mainAxisSpacing: 13,
        childAspectRatio: Dimens.widthLangViewAll / Dimens.heightLangViewAll,
      ),
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int position) {
          return Container(
            height: Dimens.heightLangViewAll,
            width: Dimens.widthLangViewAll,
            alignment: Alignment.center,
            child: InkWell(
              borderRadius: BorderRadius.circular(Dimens.heightLangViewAll / 2),
              focusColor: white,
              onTap: () async {
                printLog("Clicked on position ==> $position");
                final videoByIDProvider = Provider.of<VideoByIDProvider>(context, listen: false);
                videoByIDProvider.setLoading(true);
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) {
                      return ContentByID(
                        sectionViewAllProvider.sectionDetailList?[position].id ?? 0,
                        sectionViewAllProvider.sectionDetailList?[position].name ?? "",
                        "ByLanguage",
                      );
                    },
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimens.heightLangViewAll / 2),
                clipBehavior: Clip.antiAliasWithSaveLayer,
                child: MyNetworkImage(
                  imageUrl: sectionViewAllProvider.sectionDetailList?[position].image.toString() ?? "",
                  fit: BoxFit.fill,
                  height: Dimens.heightLangViewAll,
                  width: Dimens.widthLangViewAll,
                ),
              ),
            ),
          );
        },
        childCount: sectionViewAllProvider.sectionDetailList?.length ?? 0,
      ),
    );
  }

  Widget _buildGenres() {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 13,
        mainAxisSpacing: 13,
        childAspectRatio: Dimens.widthGen / Dimens.heightGen,
      ),
      delegate: SliverChildBuilderDelegate(
        (BuildContext context, int position) {
          return Container(
            height: Dimens.heightGen,
            width: Dimens.widthGen,
            alignment: Alignment.center,
            child: InkWell(
              focusColor: white,
              borderRadius: BorderRadius.circular(Dimens.cardRadius),
              onTap: () async {
                printLog("Clicked on position ==> $position");
                final videoByIDProvider = Provider.of<VideoByIDProvider>(context, listen: false);
                videoByIDProvider.setLoading(true);
                if (!mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) {
                      return ContentByID(
                        sectionViewAllProvider.sectionDetailList?[position].id ?? 0,
                        sectionViewAllProvider.sectionDetailList?[position].name ?? "",
                        "ByCategory",
                      );
                    },
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Dimens.widthGen / 2),
                clipBehavior: Clip.antiAliasWithSaveLayer,
                child: MyNetworkImage(
                  imageUrl: sectionViewAllProvider.sectionDetailList?[position].image.toString() ?? "",
                  fit: BoxFit.fill,
                  height: Dimens.heightGen,
                  width: Dimens.widthGen,
                ),
              ),
            ),
          );
        },
        childCount: sectionViewAllProvider.sectionDetailList?.length ?? 0,
      ),
    );
  }
}
