import 'package:enjogerere/pages/loginsocial.dart';
import 'package:enjogerere/pages/genreslanguages.dart';
import 'package:enjogerere/pages/profile.dart';
import 'package:enjogerere/pages/searchcontent.dart';
import 'package:enjogerere/pages/settings.dart';

import 'package:enjogerere/pages/tvhome.dart';
import 'package:enjogerere/pages/tvrentstore.dart';
import 'package:enjogerere/pages/tvwatchlist.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/subscription/subscription.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class MyPageBuilder extends StatefulWidget {
  final SidebarXController controller;

  const MyPageBuilder({
    super.key,
    required this.controller,
  });

  @override
  State<MyPageBuilder> createState() => _MyPageBuilderState();
}

class _MyPageBuilderState extends State<MyPageBuilder> {
  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final provider=context.watch<HomeProvider>();
        final scope='${Constant.userID ?? 'guest'}:${Constant.userIsKid}:${widget.controller.selectedIndex}:${provider.sectionTypeModel.result?.map((e)=>e.id).join(',')}';
        return KeyedSubtree(key:ValueKey('tv-page-$scope'),child:_pageByIndex(context,widget.controller.selectedIndex));
      },
    );
  }

  Widget _pageByIndex(BuildContext context, int index) {
    final homeProvider = context.read<HomeProvider>();
    final sections = homeProvider.sectionTypeModel.result ?? [];

    if (index < 0 || index >= sections.length) {
      return TVHome(pageName: '', controller: widget.controller);
    }

    final name = sections[index].name ?? "";

    if ((Constant.userID ?? '').trim().isEmpty && !const {'Home', 'Settings', 'Login'}.contains(name)) {
      return LoginSocial(controller: widget.controller);
    }
    switch (name) {
      case 'Login':
        return LoginSocial(controller: widget.controller);

      case 'Home':
        return TVHome(pageName: '', controller: widget.controller);

      case 'Search':
        return SearchContent(controller: widget.controller);

      case 'My Profile':
        return Settings(controller: widget.controller);

      case 'Watchlist':
        return TVWatchList(controller: widget.controller);

      case 'Store':
        return TVRentStore(controller: widget.controller);

      case 'Genres & Languages':
        return GenresLanguages(controller: widget.controller);

      case 'Settings':
        return Settings(controller: widget.controller);

      case 'Subscribe':
        return Subscription(
          controller: widget.controller,
          fromPage: "home",
        );

      default:

        /// API dynamic section
        return TVHome(pageName: name, controller: widget.controller);
    }
  }

  void openDetailPage(BuildContext context) {
    debugPrint(
        "openDetailPage videoId ===> ${Constant.detailIDList['videoId']}");
    debugPrint(
        "openDetailPage upcomingType => ${Constant.detailIDList['upcomingType']}");
    debugPrint(
        "openDetailPage videoType => ${Constant.detailIDList['videoType']}");
    debugPrint(
        "openDetailPage typeId ====> ${Constant.detailIDList['typeId']}");
    int videoId, subVideoType, videoType, typeId;
    videoId = Constant.detailIDList['videoId'] ?? 0;
    subVideoType = Constant.detailIDList['upcomingType'] ?? 0;
    videoType = Constant.detailIDList['videoType'] ?? 0;
    typeId = Constant.detailIDList['typeId'] ?? 0;

    if (!(context.mounted)) return;
    Utils.openDetails(
      context: context,
      controller: widget.controller,
      videoId: videoId,
      subVideoType: subVideoType,
      videoType: videoType,
      typeId: typeId,
    );
  }
}

