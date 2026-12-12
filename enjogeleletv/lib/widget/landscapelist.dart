import 'package:enjogerere/widget/tv_poster_title_artwork.dart';
import 'package:enjogerere/widget/tv_watching_progress.dart';
import 'package:enjogerere/widget/tv_card_tag.dart';
import 'package:enjogerere/utils/tv_anchor_scroll.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/utils/tv_browse_presentation.dart';
import 'package:enjogerere/utils/tv_browse_memory.dart';
import 'package:enjogerere/widget/tv_dialog.dart';
import 'package:enjogerere/utils/tv_images.dart';
// ignore_for_file: deprecated_member_use

import 'package:enjogerere/model/sectionlistmodel.dart' as section;
import 'package:enjogerere/pages/tvvideosbyid.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/playerprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/utils/tv_shelf_layout.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class LandscapeList extends StatefulWidget {
  final dynamic sectionDataList;
  final section.Result sectionData;
  final int? sectionPos;
  final String? dataType, dataFrom;
  final int? typeId;
  final int? index;

  const LandscapeList({
    super.key,
    required this.sectionDataList,
    required this.sectionData,
    required this.sectionPos,
    required this.dataType,
    required this.dataFrom,
    required this.typeId,
    required this.index,
    required SidebarXController controller,
  }) : _controller = controller;

  final SidebarXController _controller;

  @override
  State<LandscapeList> createState() => _LandscapeListState();
}

class _LandscapeListState extends State<LandscapeList> {
  dynamic dataList = [];

  late TvAnchorScroll _scrollController;
  late SectionDataProvider sectionDataProvider;
  late HomeProvider homeProvider;
  bool _detailLoadTriggered = false;
  int _lastFocusedIndex = -1;

  // TV browsing uses the same landscape geometry for every catalogue rail.
  TvShelfLayout get _layout {
    final size = MediaQuery.sizeOf(context);
    if (widget.dataFrom == 'Home') {
      return TvShelfLayout.home(size.width,size.height,
        configuredWidth: TvPresentationScope.of(context)==null ? null :
          tvUiDimension(context,'card_width',180).clamp(100.0,(size.width-100)/5-10)*1.2,
        captionHeight: 0);
    }
    return TvPresentationScope.of(context)==null
        ? TvShelfLayout.landscapeFor(size.width)
        : TvShelfLayout.landscapeWidth(tvUiDimension(context,'card_width',180).clamp(100.0,(size.width-100)/5-10)*1.2);
  }

  double? _paintedExtent;
  void _syncGeometry(){
    final extent=_layout.width+tvUiDimension(context,'rail_gap',6);
    if(_paintedExtent==extent)return;
    _paintedExtent=extent;
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(mounted&&homeProvider.homeFocusedIndex==widget.index)
        _scrollToFocusedItem(homeProvider.sectionItemFocusedIndex);
    });
  }

  @override
  void dispose() {
    TvImagePreloader.cancel(this);
    _scrollController.removeListener(_onScroll);
    homeProvider.removeListener(_onHomeProviderFocusChange);
    _scrollController.dispose();
    dataList = [];
    super.dispose();
  }

  @override
  void initState() {
    debugPrint("dataFrom =========> ${widget.dataFrom}");
    sectionDataProvider =
        Provider.of<SectionDataProvider>(context, listen: false);
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    dataList = widget.sectionDataList as List<section.Data>?;
    _scrollController = TvAnchorScroll();

    _scrollController.addListener(_onScroll);
    homeProvider.addListener(_onHomeProviderFocusChange);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && homeProvider.homeFocusedIndex == widget.index) {
        _scrollToFocusedItem(homeProvider.sectionItemFocusedIndex);
      }
    });
    super.initState();
  }

  void _onHomeProviderFocusChange() {
    if (!mounted) return;
    if (homeProvider.homeFocusedIndex == widget.index) {
      final index = homeProvider.sectionItemFocusedIndex;
      if (_lastFocusedIndex != index) {
        _lastFocusedIndex = index;
        _scrollToFocusedItem(index);
      }
      _checkPagination(homeProvider);

      if (widget.sectionData.contentLoader) {
        _scrollToLoader();
      }
    }
  }

  Future<void> openDetailPage(int dataPos, int videoId, int subVideoType,
      int videoType, int typeId) async {
    if ((Constant.userID ?? "").trim().isEmpty) { Utils.openLogin(context: context, controller: widget._controller); return; }
    debugPrint("videoId ==========> $videoId");
    debugPrint("videoType ==========> $videoType");
    debugPrint("typeId ==========> $typeId");
    debugPrint("typeId ==========> ${widget.dataType}");
    final item =
        (dataList != null && dataPos >= 0 && dataPos < dataList!.length)
            ? dataList![dataPos]
            : null;
    final String? title = item?.name;
    final String? thumbnail = item?.thumbnail;
    final String? landscape = item?.landscape;

    if (widget.dataType == "ByLanguage" ||
        widget.dataType == "ByCategory" ||
        widget.dataType == "ByChannel") {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) {
            return TVVideosByID(
              dataList?[dataPos].id ?? 0,
              widget.typeId ?? 0,
              dataList?[dataPos].name ?? "",
              videoId,
              widget.dataType ?? "",
              controller: widget._controller,
            );
          },
        ),
      );
    } else {
      if (!mounted) return;
      Utils.openDetails(
        context: context,
        controller: widget._controller,
        videoId: videoId,
        subVideoType: subVideoType,
        videoType: videoType,
        typeId: typeId,
        title: title,
        thumbnail: thumbnail,
        landscape: landscape,
      );
    }
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    /// 🔒 HARD GUARDS
    if (_detailLoadTriggered) return;
    if (widget.sectionData.contentLoader) return;
    if (!widget.sectionData.hasMore) return;
    if (!position.atEdge) return;

    /// 🔥 ONLY WHEN SCROLLED TO END
    if (position.pixels >= position.maxScrollExtent) {
      _detailLoadTriggered = true;

      sectionDataProvider
          .getSectionDetailList(sectionId: widget.sectionData.id!)
          .then((_) {
        _detailLoadTriggered = false;
      });
    }
  }

  void _scrollToFocusedItem(int index) {
    if (dataList is List && index >= 0) {
      TvImagePreloader.warm(
          this,
          context,
          [
          if(index<(dataList as List).length)TvImageSpec(tvFirstArtwork([dataList[index].landscape,dataList[index].thumbnail]),const Size(1280,720)),
          ...(dataList as List).skip(index+1).take(3).map((item) => TvImageSpec(
              _layout.width > _layout.height
                  ? (item.landscape ?? item.thumbnail ?? '')
                  : (item.thumbnail ?? ''),
              Size(_layout.width, _layout.height)))]);
    }
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    // Fixed leading focus anchor: the row moves, the selected card stays put.
    final target=(index * (_layout.width+tvUiDimension(context,'rail_gap',6))).clamp(0.0,position.maxScrollExtent);
    _scrollController.align(target,reducedMotion:MediaQuery.disableAnimationsOf(context));
  }

  void _checkPagination(HomeProvider home) {
    if (_detailLoadTriggered) return;
    if (widget.sectionData.contentLoader) return;
    if (!widget.sectionData.hasMore) return;

    final bool isThisSectionFocused = home.homeFocusedIndex == widget.index;

    final bool isLastItemFocused = home.sectionItemFocusedIndex ==
        (widget.sectionData.data?.length ?? 0) - 1;

    if (isThisSectionFocused && isLastItemFocused) {
      _detailLoadTriggered = true;

      sectionDataProvider
          .getSectionDetailList(sectionId: widget.sectionData.id!)
          .whenComplete(() {
        // allow NEXT pagination only after data updates
        _detailLoadTriggered = false;
      });
    }
  }

  void _scrollToLoader() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;

    _scrollController.animateTo(
      position.maxScrollExtent,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void _showItemMenu(BuildContext context, int index) {
    final item = dataList[index];
    final isContinueWatching =
        widget.sectionData.videoType == Constant.continueWatchType;

    if (!isContinueWatching) return;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return TvDialogShell(
          title: MyText(
            color: white,
            text: "Options",
            fontsizeNormal: 18,
            fontweight: FontWeight.w600,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: MyText(
                  color: white,
                  text: "Remove from Continue Watching",
                  fontsizeNormal: 16,
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _removeFromContinueWatching(item);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(),
              child: MyText(
                color: white.withValues(alpha: 0.7),
                text: "Cancel",
                fontsizeNormal: 16,
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _removeFromContinueWatching(dynamic item) async {
    try {
      final playerProvider =
          Provider.of<PlayerProvider>(context, listen: false);
      await playerProvider.removeFromContinue(
        item.id,
        item.videoType ?? 0,
        item.subVideoType ?? 0,
      );

      // Refresh the section data to update the UI
      sectionDataProvider.getSectionList(
        homeProvider.sectionTypeModel.result?[homeProvider.selectedIndex].id,
        homeProvider.sectionTypeModel.result?[homeProvider.selectedIndex].id ==
                0
            ? "1"
            : "2",
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: MyText(
              color: white,
              text: "Removed from Continue Watching",
              fontsizeNormal: 14,
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint("Error removing from continue watching: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: MyText(
              color: white,
              text: "Failed to remove item",
              fontsizeNormal: 14,
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant oldWidget) {
    super.didUpdateWidget(oldWidget);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final home = context.read<HomeProvider>();

      if (home.homeFocusedIndex == widget.index) {
        _scrollToFocusedItem(home.sectionItemFocusedIndex);
      }

      _checkPagination(home);

      if (widget.sectionData.contentLoader &&
          home.homeFocusedIndex == widget.index) {
        _scrollToLoader();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollMetricsNotification>(
      onNotification:(notification){
        WidgetsBinding.instance.addPostFrameCallback((_){
          if(mounted&&homeProvider.homeFocusedIndex==widget.index)
            _scrollToFocusedItem(homeProvider.sectionItemFocusedIndex);
        });
        return false;
      },child:SizedBox(
        width: MediaQuery.of(context).size.width,
        height: _layout.shelfHeight,
        child: Consumer<SectionDataProvider>(
            builder: (context, sectionDataProvider, child) {
          dataList = widget.sectionDataList as List<section.Data>?;
          _syncGeometry();
          final itemWidth=_layout.width,itemHeight=_layout.height;
          return GestureDetector(onHorizontalDragUpdate:(d)=>_scrollController.drag(d.delta.dx),
            onHorizontalDragCancel:()=>_finishDrag(),onHorizontalDragEnd:(_)=>_finishDrag(),child:ListView.builder(
            key: PageStorageKey(
                'tv-shelf-${widget.sectionData.id}-${widget.sectionData.videoType}'),
            controller: _scrollController,
            cacheExtent: 100,
            addAutomaticKeepAlives: false,
            addRepaintBoundaries: true,
            physics:const NeverScrollableScrollPhysics(),
            clipBehavior: Clip.none,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.fromLTRB(20, 8,
                (_scrollController.hasClients ? _scrollController.position.viewportDimension - itemWidth : MediaQuery.sizeOf(context).width - itemWidth).clamp(20.0, double.infinity), 8),
            itemCount:
                dataList.length + (widget.sectionData.contentLoader ? 1 : 0),
            itemExtent:itemWidth+tvUiDimension(context,'rail_gap',6),
            itemBuilder: (context, index) {
              if (index >= dataList.length &&
                  widget.sectionData.contentLoader) {
                return const SizedBox(
                  width: 80,
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: white,
                    ),
                  ),
                );
              }

              return Padding(padding:EdgeInsets.only(right:tvUiDimension(context,'rail_gap',6)),child:Selector<HomeProvider, bool>(
                selector: (_, provider) => provider.pageFocus &&
                    provider.homeFocusedIndex == widget.index && provider.sectionItemFocusedIndex == index,
                builder: (context, focused, _) => Semantics(
                  label: dataList[index].name ?? '', button: true, focusable: true, focused: focused,
                  child: GestureDetector(
                    onTap: () {
                      homeProvider.setTVBrowseFocus(widget.index ?? 0, index, showHero: false);
                      openDetailPage(index, dataList[index].id ?? 0, dataList[index].subVideoType ?? 0,
                        tvBrowseVideoType(widget.sectionData.videoType, dataList[index].videoType), dataList[index].typeId ?? 0);
                    },
                    onLongPress: () => _showItemMenu(context, index),
                    child: SizedBox(
                      key: ValueKey('tv-card-${widget.sectionData.id}-$index'),
                      width: itemWidth,
                      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(height:itemHeight,width:itemWidth,child:ClipRRect(borderRadius:BorderRadius.circular(tvUiDimension(context,'corner_radius',12)),child: Stack(fit:StackFit.expand,children:[MyNetworkImage(
                          imageUrl: TvPresentationScope.of(context)?.artwork('content.${dataList[index].videoType}.${dataList[index].id}') ?? dataList[index].tvMetadata.posterArtwork ?? _getImageUrl(index), fallbackUrl:_getImageUrl(index),fit: TvBrowsePresentation.forItem(dataList[index], widget.sectionData.videoType).contain ? BoxFit.contain : BoxFit.cover, imgWidth: itemWidth, imgHeight: itemHeight),
                          TvPosterTitleArtwork(url:dataList[index].tvMetadata.titleLogo,fallback:dataList[index].tvMetadata.titleLogoFallback),
                          TvPartMarker(metadata:dataList[index].tvMetadata),
                          TvCardTag(metadata:dataList[index].tvMetadata,focused:focused,screen:'home',section:'${widget.sectionData.id}',content:'${dataList[index].videoType==2?'series':'movie'}.${dataList[index].id}'),
                          if(widget.sectionData.videoType==Constant.continueWatchType)Positioned(left:0,right:0,bottom:0,child:TvWatchingProgress(key:ValueKey('tv-progress-${dataList[index].id}'),position:dataList[index].stopTime,duration:dataList[index].videoDuration)),
                      ]))),
                      ]),
                    ),
                  ),
                ),
              ));
            },
          ));
        })));
  }

  void _finishDrag(){
    final index=_scrollController.settle(_layout.width+tvUiDimension(context,'rail_gap',6),dataList?.length ?? 0);
    homeProvider.setTVBrowseFocus(widget.index ?? 0,index,showHero:false);
    _scrollToFocusedItem(index);
  }

  String _getImageUrl(int index) {
    final item = dataList[index];

    if (widget.dataType == "ByLanguage" || widget.dataType == "ByCategory") {
      return widget.sectionData.videoType == Constant.channelType
          ? item.portraitImg ?? ""
          : TvBrowsePresentation.forItem(item, widget.sectionData.videoType).image;
    }

    if (widget.sectionData.videoType == Constant.channelType) {
      return item.landscapeImg ?? '';
    }
    if (_layout.width > _layout.height &&
        (item.landscape?.isNotEmpty ?? false)) return item.landscape!;
    return item.thumbnail ?? '';
  }
}

