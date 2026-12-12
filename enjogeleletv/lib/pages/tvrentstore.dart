import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'dart:developer';

import 'package:enjogerere/shimmer/shimmerutils.dart';
import 'package:enjogerere/utils/dimens.dart';
import 'package:enjogerere/provider/rentstoreprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/mytext.dart';
import 'package:enjogerere/widget/nodata.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class TVRentStore extends StatefulWidget {
  const TVRentStore({
    super.key,
    required SidebarXController controller,
  }) : _controller = controller;

  final SidebarXController _controller;

  @override
  State<TVRentStore> createState() => TVRentStoreState();
}

class TVRentStoreState extends State<TVRentStore> {
  late RentStoreProvider rentStoreProvider;
  final _storeFocus=FocusNode();HomeProvider? _home;
  void _restoreFocus(){if(!mounted||_home?.isSidebarExpanded!=1)return;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&_home?.isSidebarExpanded==1&&ModalRoute.of(context)?.isCurrent!=false)_storeFocus.requestFocus();});}
  void _exit(){_home?.setSidebarExpanded(0);_home?.setSidebarFocusNode();}
  @override
  void initState() {
    super.initState();
    rentStoreProvider = Provider.of<RentStoreProvider>(context, listen: false);
    if(Constant.isTV){_home=context.read<HomeProvider>();_home!.addListener(_restoreFocus);WidgetsBinding.instance.addPostFrameCallback((_)=>_restoreFocus());}
    _getData();
  }

  Future<void> _getData() async {
    await rentStoreProvider.getRentVideoList();
    Future.delayed(Duration.zero).then((value) {
      if (!mounted) return;
      setState(() {});
    });
  }

  @override
  void dispose() {
    _home?.removeListener(_restoreFocus);_storeFocus.dispose();
    rentStoreProvider.clearRentStoreProvider();
    super.dispose();
  }

  Future<void> _openDetailPage(
      int? videoId, int? subVideoType, int? videoType, int? typeId) async {
    if (!mounted) return;
    Utils.openDetails(
      context: context,
      controller: widget._controller,
      videoId: videoId ?? 0,
      subVideoType: subVideoType ?? 0,
      videoType: videoType ?? 0,
      typeId: typeId ?? 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    if(Constant.isTV)return Scaffold(backgroundColor:tvUiColor(context,'background',appBgColor),body:Padding(padding:const EdgeInsets.fromLTRB(40,24,24,16),
      child:Consumer<RentStoreProvider>(builder:(context,p,_) {

        return TvCatalogueGrid(presentationPage:'store',focusNode:_storeFocus,onExitLeft:_exit,onExitUp:_exit,onExitBack:_exit,
          items:[for(final item in p.rentModel.result ?? [])TvGridItem(id:'${item.videoType}:${item.id}',title:item.name ?? '',vjName:item.tvMetadata.vjName,titleLogo:item.tvMetadata.titleLogo,metadata:item.tvMetadata,
            image:(item.landscape?.isNotEmpty ?? false)?item.landscape!:item.thumbnail ?? '',description:item.description ?? '',
            onPressed:()=>Utils.openDetails(context:context,controller:widget._controller,videoId:item.id ?? 0,subVideoType:item.subVideoType ?? 0,
              videoType:item.videoType ?? 0,typeId:item.typeId ?? 0,title:item.name,thumbnail:item.thumbnail,landscape:item.landscape))]);
      })));
    if (kIsWeb || Constant.isTV) {
      return Scaffold(
        backgroundColor: tvUiColor(context,'background',appBgColor),
        body: SafeArea(
          child: _buildRentStore(),
        ),
      );
    } else {
      return Scaffold(
        backgroundColor: tvUiColor(context,'background',appBgColor),
        appBar: Utils.myAppBar(context, "stor", true),
        body: SafeArea(
          child: _buildRentStore(),
        ),
      );
    }
  }

  Widget _buildRentStore() {
    final rentStoreProvider =
        Provider.of<RentStoreProvider>(context, listen: false);
    return Container(
      width: MediaQuery.of(context).size.width,
      constraints: const BoxConstraints.expand(),
      child: SingleChildScrollView(
        child: (rentStoreProvider.loading)
            ? ShimmerUtils.buildRentShimmer(
                context, Dimens.heightLand, Dimens.widthLand)
            : ((rentStoreProvider.rentModel.status == 200)
                ? Column(
                    children: [
                      const SizedBox(height: 8),
                      _buildRentVideos(),
                      const SizedBox(height: 22),
                      // _buildRentTVShows(),
                      // const SizedBox(height: 20),
                    ],
                  )
                : const NoData(title: '', subTitle: '')),
      ),
    );
  }

  Widget _buildRentVideos() {
    if (rentStoreProvider.rentModel.result != null) {
      return Column(
        children: [
          Container(
            width: MediaQuery.of(context).size.width,
            padding: const EdgeInsets.only(left: 20, right: 20),
            constraints: const BoxConstraints(minHeight: 30),
            alignment: Alignment.centerLeft,
            child: Row(
              children: [
                FittedBox(
                  child: Container(
                    constraints:
                        const BoxConstraints(minHeight: 20, minWidth: 20),
                    padding: const EdgeInsets.all(3),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: complimentryColor,
                      borderRadius: BorderRadius.zero,
                    ),
                    child: MyText(
                      color: white,
                      text: Constant.currencySymbol,
                      textalign: TextAlign.center,
                      fontsizeNormal: 11,
                      fontsizeWeb: 12,
                      multilanguage: false,
                      maxline: 1,
                      fontweight: FontWeight.bold,
                      overflow: TextOverflow.ellipsis,
                      fontstyle: FontStyle.normal,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                MyText(
                  color: white,
                  text: "rentvideo",
                  multilanguage: true,
                  textalign: TextAlign.center,
                  fontsizeNormal: 14,
                  fontsizeWeb: 16,
                  maxline: 1,
                  fontweight: FontWeight.bold,
                  overflow: TextOverflow.ellipsis,
                  fontstyle: FontStyle.normal,
                ),
                const SizedBox(width: 5),
                MyText(
                  color: otherColor,
                  text: "(${(rentStoreProvider.rentModel.result?.length ?? 0)}",
                  textalign: TextAlign.center,
                  multilanguage: false,
                  fontsizeNormal: 11,
                  fontsizeWeb: 12,
                  maxline: 1,
                  fontweight: FontWeight.bold,
                  overflow: TextOverflow.ellipsis,
                  fontstyle: FontStyle.normal,
                ),
                const SizedBox(width: 5),
                MyText(
                  color: otherColor,
                  text: (rentStoreProvider.rentModel.result?.length ?? 0) <= 1
                      ? "video)"
                      : "videos)",
                  multilanguage: false,
                  textalign: TextAlign.center,
                  fontsizeNormal: 11,
                  fontsizeWeb: 12,
                  maxline: 1,
                  fontweight: FontWeight.bold,
                  overflow: TextOverflow.ellipsis,
                  fontstyle: FontStyle.normal,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: MediaQuery.of(context).size.width,
            height: (rentStoreProvider.rentModel.result?.length ?? 0) == 1
                ? Dimens.heightLand
                : ((rentStoreProvider.rentModel.result?.length ?? 0) > 1 &&
                        (rentStoreProvider.rentModel.result?.length ?? 0) < 7)
                    ? (Dimens.heightLand * 2)
                    : (rentStoreProvider.rentModel.result?.length ?? 0) > 6
                        ? (Dimens.heightLand * 3)
                        : (Dimens.heightLand * 2),
            child: AlignedGridView.count(
              shrinkWrap: true,
              crossAxisCount: (rentStoreProvider.rentModel.result?.length ??
                          0) ==
                      1
                  ? 1
                  : ((rentStoreProvider.rentModel.result?.length ?? 0) > 1 &&
                          (rentStoreProvider.rentModel.result?.length ?? 0) < 7)
                      ? 2
                      : (rentStoreProvider.rentModel.result?.length ?? 0) > 6
                          ? 3
                          : 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              itemCount: (rentStoreProvider.rentModel.result?.length ?? 0),
              padding: const EdgeInsets.only(left: 20, right: 20),
              physics: const AlwaysScrollableScrollPhysics(),
              scrollDirection: Axis.horizontal,
              itemBuilder: (BuildContext context, int position) {
                return Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    focusColor: white,
                    borderRadius: BorderRadius.zero,
                    onTap: () {
                      log("Clicked on position ==> $position");
                      _openDetailPage(
                        rentStoreProvider.rentModel.result?[position].id ?? 0,
                        rentStoreProvider
                                .rentModel.result?[position].subVideoType ??
                            0,
                        rentStoreProvider
                                .rentModel.result?[position].videoType ??
                            0,
                        rentStoreProvider.rentModel.result?[position].typeId ??
                            0,
                      );
                    },
                    child: Container(
                      padding: (!kIsWeb && !Constant.isTV)
                          ? const EdgeInsets.all(0)
                          : const EdgeInsets.all(2.0),
                      child: Stack(
                        alignment: Alignment.topRight,
                        children: [
                          Container(
                            width: Dimens.widthLand,
                            height: Dimens.heightLand,
                            alignment: Alignment.center,
                            child: ClipRRect(
                              borderRadius: BorderRadius.zero,
                              child: MyNetworkImage(
                                imageUrl: rentStoreProvider
                                        .rentModel.result?[position].landscape
                                        .toString() ??
                                    "",
                                fit: BoxFit.cover,
                                imgHeight: Dimens.heightLand,
                                imgWidth: Dimens.widthLand,
                              ),
                            ),
                          ),
                          // VJ TAG (Top-Left)
                          Positioned(
                            top: 8,
                            left: 0,
                            child: Utils.buildVJTAG(
                              context: context,
                              languageId: rentStoreProvider
                                  .rentModel.result?[position].languageId,
                            ),
                          ),
                          FittedBox(
                            child: Container(
                              constraints: const BoxConstraints(
                                minHeight: 15,
                                minWidth: 30,
                              ),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.all(5),
                              decoration: const BoxDecoration(
                                color: colorPrimary,
                                borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(3),
                                    topRight: Radius.circular(4),
                                    bottomLeft: Radius.circular(8),
                                    bottomRight: Radius.circular(3)),
                              ),
                              child: MyText(
                                color: black,
                                text:
                                    "${Constant.currencySymbol} ${rentStoreProvider.rentModel.result?[position].price.toString() ?? "0"}",
                                textalign: TextAlign.center,
                                fontsizeNormal: 10,
                                fontsizeWeb: 12,
                                fontweight: FontWeight.w700,
                                maxline: 1,
                                multilanguage: false,
                                overflow: TextOverflow.ellipsis,
                                fontstyle: FontStyle.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      );
    } else {
      return const NoData(title: '', subTitle: '');
    }
  }
}
