import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'package:enjogerere/model/watchlistmodel.dart';
import 'package:enjogerere/pages/tvmoviedetails.dart';
import 'package:enjogerere/pages/tvshowdetails.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/watchlistprovider.dart';
import 'package:enjogerere/utils/constant.dart';

import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

class TVWatchList extends StatefulWidget {
  final SidebarXController controller;
  const TVWatchList({super.key,required this.controller});
  @override State<TVWatchList> createState()=>_TVWatchListState();
}
class _TVWatchListState extends State<TVWatchList> {
  late WatchlistProvider provider;
  late HomeProvider homeProvider;
  final _watchlistFocusNode=FocusNode();
  @override void initState(){super.initState();provider=context.read<WatchlistProvider>();homeProvider=context.read<HomeProvider>();homeProvider.addListener(_focusChanged);WidgetsBinding.instance.addPostFrameCallback((_){if(mounted){provider.getWatchlist();if(homeProvider.isSidebarExpanded==1)_watchlistFocusNode.requestFocus();}});}
  void _focusChanged(){if(!mounted||homeProvider.isSidebarExpanded!=1||!homeProvider.contentFocusNode.hasPrimaryFocus)return;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&homeProvider.isSidebarExpanded==1&&homeProvider.contentFocusNode.hasPrimaryFocus&&ModalRoute.of(context)?.isCurrent!=false)_watchlistFocusNode.requestFocus();});}
  void _exit(){if(homeProvider.isSidebarExpanded==0)return;homeProvider.setSidebarExpanded(0);WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&homeProvider.isSidebarExpanded==0&&ModalRoute.of(context)?.isCurrent!=false)homeProvider.setSidebarFocusNode();});}
  void _browse(){final index=homeProvider.homePageIndex;if(index<0)return;widget.controller.selectIndex(index);homeProvider.setTVBrowseFocus(-1,-1,showHero:true);homeProvider.setSidebarExpanded(1);homeProvider.setContentFocusNode();}
  @override void dispose(){homeProvider.removeListener(_focusChanged);_watchlistFocusNode.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(backgroundColor:tvUiColor(context,'background',appBgColor),body:Padding(padding:const EdgeInsets.fromLTRB(40,24,24,16),child:Consumer<WatchlistProvider>(builder:(context,p,_){
    final list=p.watchlistModel.result ?? <Result>[];
    if(list.isEmpty){return Focus(focusNode:_watchlistFocusNode,onFocusChange:(_){if(mounted)setState((){});},onKeyEvent:(node,event){if(event is KeyRepeatEvent)return KeyEventResult.handled;if(event is! KeyDownEvent)return KeyEventResult.ignored;final key=event.logicalKey;if(isTvBack(key)||key==LogicalKeyboardKey.arrowLeft){_exit();return KeyEventResult.handled;}if(isTvActivate(key)){if(!p.loading){if(p.loadFailed)p.getWatchlist();else _browse();}return KeyEventResult.handled;}return KeyEventResult.ignored;},child:Center(child:p.loading?const CircularProgressIndicator():Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.bookmark_outline,size:64,color:Colors.white70),const SizedBox(height:20),Text(p.loadFailed?'Watchlist needs a refresh':'Your watchlist looks lonely',style:TextStyle(color:Colors.white,fontSize:26,fontWeight:FontWeight.w600)),const SizedBox(height:10),Text(p.loadFailed?'We couldn’t refresh your saved titles.':'Add movies and series you love to find them here anytime.',style:TextStyle(color:Colors.white70,fontSize:16)),const SizedBox(height:24),GestureDetector(onTap:p.loadFailed?()=>p.getWatchlist():_browse,child:TvFocusHighlight(focused:_watchlistFocusNode.hasFocus,child:Padding(padding:const EdgeInsets.symmetric(horizontal:24,vertical:12),child:Text(p.loadFailed?'Try again':'Explore Movies',style:TextStyle(color:Colors.white,fontSize:18)))))])));}
    return Stack(children:[TvCatalogueGrid(presentationPage:'watchlist',focusNode:_watchlistFocusNode,onExitLeft:_exit,onExitBack:_exit,onExitUp:_exit,
      onEnd:()=>p.getWatchlist(isLoadMore:true),items:[for(var i=0;i<list.length;i++)TvGridItem(id:'${list[i].videoType}:${list[i].id}',title:list[i].name ?? '',vjName:list[i].tvMetadata.vjName,titleLogo:list[i].tvMetadata.titleLogo,metadata:list[i].tvMetadata,description:list[i].description ?? '',image:(list[i].landscape?.isNotEmpty ?? false)?list[i].landscape!:list[i].thumbnail ?? '',onPressed:()=>_openDetails(list[i]),onOptions:()=>_remove(p,list[i],i))]),if(p.loading)const Center(child:CircularProgressIndicator())]);
  })));
  void _remove(WatchlistProvider p,Result item,int index){if(Constant.userID==null){Utils.openLogin(context:context,controller:widget.controller);return;}p.setBookMark(context,index,item.typeId,item.videoType,item.id,0,item.subVideoType);}
  Future<void> _openDetails(Result item) async {
    if (!mounted) return;

    final videoType = item.videoType ?? 0;
    final subType = item.subVideoType ?? 0;

    if ((videoType == Constant.genresType ||
            videoType == Constant.languageType ||
            videoType == Constant.upcomingContentType ||
            videoType == Constant.channelContentType ||
            // videoType == Constant.kidsContentType || // Kids disabled
            videoType == Constant.continueWatchType) &&
        subType == 1) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TVMovieDetails(
            item.id ?? 0,
            subType,
            videoType,
            item.typeId ?? 0,
            controller: widget.controller,
          ),
        ),
      );
    } else if ((videoType == Constant.genresType ||
            videoType == Constant.languageType ||
            videoType == Constant.upcomingContentType ||
            videoType == Constant.channelContentType ||
            // videoType == Constant.kidsContentType || // Kids disabled
            videoType == Constant.continueWatchType) &&
        subType == 2) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TVShowDetails(
            item.id ?? 0,
            subType,
            videoType,
            item.typeId ?? 0,
            controller: widget.controller,
          ),
        ),
      );
    } else if (videoType == Constant.showContentType) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TVShowDetails(
            item.id ?? 0,
            subType,
            videoType,
            item.typeId ?? 0,
            controller: widget.controller,
          ),
        ),
      );
    } else if (videoType == Constant.movieContentType) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TVMovieDetails(
            item.id ?? 0,
            subType,
            videoType,
            item.typeId ?? 0,
            controller: widget.controller,
          ),
        ),
      );
    }
  }
}
