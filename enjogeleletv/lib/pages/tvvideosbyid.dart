import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/utils/tv_shelf_layout.dart';
import 'dart:async';

import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/shimmer/shimmerutils.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/dimens.dart';
import 'package:enjogerere/provider/videobyidprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/focusbase.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/widget/nodata.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class TVVideosByID extends StatefulWidget {
  final String appBarTitle, layoutType;
  final int itemID, typeId, id;
  const TVVideosByID(
    this.itemID,
    this.typeId,
    this.appBarTitle,
    this.id,
    this.layoutType, {
    super.key,
    required SidebarXController controller,
  }) : _controller = controller;

  final SidebarXController _controller;

  @override
  State<TVVideosByID> createState() => TVVideosByIDState();
}

class TVVideosByIDState extends State<TVVideosByID> {
  late VideoByIDProvider videoByIDProvider;
  late HomeProvider homeProvider;
  final _catalogueFocus=FocusNode();
  final _backFocus=FocusNode();
  List<FocusNode> _gridFocusNodes = [];
  final ScrollController _scrollController = ScrollController();
  bool _initialGridFocusDone = false;
  int preSidebarExpanded = 0;
  bool gridFocusNodes = false;

  @override
  void initState() {
    videoByIDProvider = Provider.of<VideoByIDProvider>(context, listen: false);
    homeProvider = Provider.of<HomeProvider>(context, listen: false);
    _scrollController.addListener(_nestedScrollListener);

    super.initState();
    _getData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      preSidebarExpanded = homeProvider.isSidebarExpanded;
      homeProvider.setSidebarExpanded(4);
    });
  }

  _nestedScrollListener() {
    if (_scrollController.hasClients &&
        _scrollController.offset >=
            _scrollController.position.maxScrollExtent - 100 &&
        !_scrollController.position.outOfRange &&
        (videoByIDProvider.isMorePage ?? false)) {
      if (!videoByIDProvider.loadMore) {
        videoByIDProvider.setLoadMore(true);
        _fetchNewData(videoByIDProvider.currentPage ?? 0);
      }
    }
  }

  Future<void> _fetchNewData(int nextPage) async {
    debugPrint("isMorePage  ======> ${videoByIDProvider.isMorePage}");
    debugPrint("currentPage ======> ${videoByIDProvider.currentPage}");
    debugPrint("totalPage   ======> ${videoByIDProvider.totalPage}");
    debugPrint("nextPage   ======> $nextPage");

    if (widget.layoutType == "ByCategory") {
      await videoByIDProvider.getVideoByCategory(widget.id, (nextPage + 1));
    } else if (widget.layoutType == "ByLanguage") {
      await videoByIDProvider.getVideoByLanguage(widget.id, (nextPage + 1));
    } else if (widget.layoutType == "ByChannel") {
      await videoByIDProvider.getVideoByChannel(widget.id, (nextPage + 1));
    } else if (widget.layoutType == "ByCast") {
      await videoByIDProvider.getVideoByCast(widget.id, (nextPage + 1));
    }

    final itemCount = videoByIDProvider.contentList?.length ?? 0;
    final currentNodesCount = _gridFocusNodes.length;

    if (!Constant.isTV && itemCount > currentNodesCount) {
      _gridFocusNodes.addAll(List.generate(
          itemCount - currentNodesCount, (_) => FocusNode()));
    }

    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients &&
            _scrollController.position.maxScrollExtent <= 0 &&
            (videoByIDProvider.isMorePage ?? false)) {
          if (!videoByIDProvider.loadMore) {
            videoByIDProvider.setLoadMore(true);
            _fetchNewData(videoByIDProvider.currentPage ?? 0);
          }
        }
      });
    });
  }

  Future<void> _getData() async {
    if (widget.layoutType == "ByCategory") {
      await videoByIDProvider.getVideoByCategory(widget.id, 1);
    } else if (widget.layoutType == "ByLanguage") {
      await videoByIDProvider.getVideoByLanguage(widget.id, 1);
    } else if (widget.layoutType == "ByChannel") {
      await videoByIDProvider.getVideoByChannel(widget.id, 1);
    } else if (widget.layoutType == "ByCast") {
      await videoByIDProvider.getVideoByCast(widget.id, 1);
    }
    final itemCount = videoByIDProvider.contentList?.length ?? 0;

    if(Constant.isTV){WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)_catalogueFocus.requestFocus();});return;}
    _gridFocusNodes = List.generate(itemCount, (_) => FocusNode());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_initialGridFocusDone && itemCount > 1) {
        _gridFocusNodes[0].requestFocus(); // ✅ focus index 1
        _initialGridFocusDone = true;
      }
    });
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients &&
            _scrollController.position.maxScrollExtent <= 0 &&
            (videoByIDProvider.isMorePage ?? false)) {
          if (!videoByIDProvider.loadMore) {
            videoByIDProvider.setLoadMore(true);
            _fetchNewData(videoByIDProvider.currentPage ?? 0);
          }
        }
      });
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

  @override
  void dispose() {
    _scrollController.removeListener(_nestedScrollListener);
    _scrollController.dispose();
    _catalogueFocus.dispose();_backFocus.dispose();
    for(final node in _gridFocusNodes){node.dispose();}
    WidgetsBinding.instance.addPostFrameCallback((_) {
      homeProvider.setSidebarExpanded(preSidebarExpanded);
    });
    super.dispose();
  }  @override
  Widget build(BuildContext context) {
    if(Constant.isTV)return Scaffold(backgroundColor:tvUiColor(context,'background',appBgColor),body:SafeArea(child:Padding(padding:const EdgeInsets.all(32),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        TvActionButton(focusNode:_backFocus,label:'Back',iconOnly:true,icon:Icons.arrow_back,onPressed:()=>Navigator.maybePop(context)),
        Expanded(child:Consumer<VideoByIDProvider>(builder:(context,p,_) {
          if(p.loading)return const Center(child:CircularProgressIndicator());
          return TvCatalogueGrid(focusNode:_catalogueFocus,onExitUp:()=>_backFocus.requestFocus(),onExitLeft:()=>_backFocus.requestFocus(),onExitBack:()=>Navigator.maybePop(context),onEnd:(){if(p.isMorePage==true&&!p.loadMore){p.setLoadMore(true);_fetchNewData(p.currentPage ?? 0);}},
            items:[for(final item in p.contentList ?? [])TvGridItem(id:'${item.videoType}:${item.id}',title:item.name ?? '',vjName:item.tvMetadata.vjName,titleLogo:item.tvMetadata.titleLogo,metadata:item.tvMetadata,
              image:(item.landscape?.isNotEmpty ?? false)?item.landscape!:item.thumbnail ?? '',description:item.description ?? '',
              onPressed:()=>Utils.openDetails(context:context,controller:widget._controller,videoId:item.id ?? 0,
                subVideoType:item.subVideoType ?? 0,videoType:item.videoType ?? 0,typeId:item.typeId ?? 0,
                title:item.name,thumbnail:item.thumbnail,landscape:item.landscape))]);
        })),
      ]))));
    debugPrint(
        "homeProvider.isSidebarExpanded ${homeProvider.isSidebarExpanded}");
    return Scaffold(
      backgroundColor: tvUiColor(context,'background',appBgColor),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (!kIsWeb) Utils.myAppBar(context, widget.appBarTitle, false),
            Expanded(
              child: Container(
                width: MediaQuery.of(context).size.width,
                constraints: const BoxConstraints.expand(),
                child: Consumer<HomeProvider>(
                  builder: (context, homeProvider, child) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;

                      /// ✅ PAGE SHOULD BE FOCUSED
                      if (homeProvider.isSidebarExpanded == 4) {
                        if (!gridFocusNodes) {
                          if (_gridFocusNodes.isNotEmpty) {
                            _gridFocusNodes[0].requestFocus();
                          }
                        }
                      }

                      /// 🚫 PAGE SHOULD BE UNFOCUSED
                      else {
                        if (gridFocusNodes) {
                          if (_gridFocusNodes.isNotEmpty) {
                            _gridFocusNodes[0].unfocus();
                          }
                        }
                      }
                    });

                    return CustomScrollView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        if (videoByIDProvider.loading)
                          SliverToBoxAdapter(
                            child: ShimmerUtils.responsiveGrid(
                              context,
                              TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).height,
                              TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).width,
                              2,
                              (kIsWeb || Constant.isTV) ? 40 : 20,
                            ),
                          )
                        else if (videoByIDProvider.videoByIdModel.status == 200 &&
                                 videoByIDProvider.contentList != null &&
                                 videoByIDProvider.contentList!.isNotEmpty)
                          ...[
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                              sliver: SliverGrid(
                                gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).width + 20,
                                  mainAxisSpacing: 20,
                                  crossAxisSpacing: 20,
                                  childAspectRatio: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).width / TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).height,
                                ),
                                delegate: SliverChildBuilderDelegate(
                                  (context, position) {
                                    return _buildGridItem(position);
                                  },
                                  childCount: videoByIDProvider.contentList!.length,
                                ),
                              ),
                            ),
                            if (videoByIDProvider.loadMore)
                              SliverToBoxAdapter(
                                child: Container(
                                  height: 50,
                                  margin: const EdgeInsets.only(top: 10, bottom: 20),
                                  child: const Center(
                                    child: CircularProgressIndicator(
                                      color: colorPrimary,
                                    ),
                                  ),
                                ),
                              ),
                          ]
                        else
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: NoData(
                              title: '',
                              subTitle: '',
                            ),
                          ),
                        const SliverToBoxAdapter(
                          child: SizedBox(height: 20),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGridItem(int position) {
    final isFocused = position < _gridFocusNodes.length ? _gridFocusNodes[position].hasFocus : false;
    final item = videoByIDProvider.contentList?[position];
    final imageUrl = (item?.landscape != null && item!.landscape!.isNotEmpty)
        ? item.landscape.toString()
        : item?.thumbnail.toString() ?? "";

    return FocusBase(
      focusColor: transparentColor,
      focusNode: position < _gridFocusNodes.length ? _gridFocusNodes[position] : FocusNode(),
      onFocus: (isFocusedVal) {
        if (isFocusedVal) {
          if (!gridFocusNodes) {
            setState(() {
              gridFocusNodes = true;
            });
          }
          if (position >= (videoByIDProvider.contentList?.length ?? 0) - 4) {
            if ((videoByIDProvider.isMorePage ?? false) && !videoByIDProvider.loadMore) {
              videoByIDProvider.setLoadMore(true);
              _fetchNewData(videoByIDProvider.currentPage ?? 0);
            }
          }
        } else {
          setState(() {
            gridFocusNodes = false;
          });
        }
        debugPrint("BuildContext context 2 $isFocusedVal");
        debugPrint("_buildVideoItem  $isFocusedVal");
        debugPrint(
            "homeProvider.isSidebarExpanded 2${homeProvider.isSidebarExpanded}");
      },
      onPressed: () {
        debugPrint("Clicked on position ==> $position");
        openDetailPage(
          position,
          (item?.videoType ?? 0) == 2 ? "showdetail" : "videodetail",
          item?.id ?? 0,
          item?.subVideoType ?? 0,
          item?.videoType ?? 0,
          item?.typeId ?? 0,
        );
      },
      child: Container(
        width: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).width,
        height: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.zero,
          boxShadow: [
            if (isFocused)
              BoxShadow(
                color: colorPrimary.withValues(alpha: 0.3),
                blurRadius: 12,
                spreadRadius: 1,
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.zero,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            alignment: AlignmentGeometry.bottomCenter,
            children: [
              Positioned.fill(
                child: MyNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.cover,
                  imgHeight: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).height,
                  imgWidth: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).width,
                ),
              ),
              if (isFocused)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.22),
                  ),
                ),
              // VJ TAG (Top-Left)
              Positioned(
                top: 8,
                left: 0,
                child: Utils.buildVJTAG(
                  context: context,
                  languageId: item?.languageId,
                ),
              ),
              // Bottom Gradient Scrim
              Container(
                width: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).width,
                height: TvShelfLayout.landscapeFor(MediaQuery.sizeOf(context).width).height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [
                      transparentColor,
                      appBgColor.withValues(alpha: 0.65),
                      appBgColor.withValues(alpha: 0.92),
                    ],
                    stops: const [0.0, 0.5, 1.0],
                  ),
                ),
              ),
              // Center Play Button Overlay on Focus
              if (isFocused)
                Positioned.fill(
                  child: Center(
                    child: Container(
                      height: 32,
                      width: 32,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.black,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
