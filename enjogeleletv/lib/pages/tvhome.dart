import 'package:enjogerere/services/tv_poster_affinity.dart';
import 'package:enjogerere/widget/tv_hero_backdrop.dart';
import 'package:enjogerere/utils/tv_readable_type.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'package:enjogerere/widget/tv_content_badges.dart';
import 'package:enjogerere/utils/tv_anchor_scroll.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:enjogerere/utils/tv_browse_presentation.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/widget/tv_preview.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'dart:async';

import 'package:enjogerere/model/sectionlistmodel.dart' as shelf;
import 'package:enjogerere/pages/tvshorts.dart';
import 'package:enjogerere/pages/tvvideosbyid.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/tv_browse_memory.dart';
import 'package:enjogerere/utils/tv_shelf_layout.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/widget/landscapelist.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/model/content_title_identity.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

/// TV-only cinematic canvas. Remote focus has one owner; catalogue order and
/// detail/player authorization remain with the existing providers and routes.
class TVHome extends StatefulWidget {
  final String? pageName;
  final SidebarXController _controller;
  const TVHome(
      {super.key,
      required this.pageName,
      required SidebarXController controller})
      : _controller = controller;
  @override
  State<TVHome> createState() => TVHomeState();
}

class TVHomeState extends State<TVHome> {
  late SectionDataProvider sectionDataProvider;
  late HomeProvider homeProvider;
  final FocusNode _contentFocusNode = FocusNode(debugLabel: 'TV browse');
  final TvAnchorScroll _scrollController = TvAnchorScroll();
  final TvBrowseMemory _memory = TvBrowseMemory();
  Timer? _artDwell;
  final _synopsisScroll=ScrollController();
  _Scene? _displayedScene;
  (String?, String?, String?)? _currentTitleArtwork;
  (String?, String?, String?)? _renderedTitleArtwork;
  String? _focusedShelf;
  int? _lastSidebarMode, _lastTab;
  bool _opening = false, _loadingMore = false, _retrying = false;
  bool _catalogueSyncQueued = false;
  bool get _inTabs => homeProvider.tvHeaderFocused;
  int _topTab = 0;
  bool _pageVisible(String slot){final config=context.getInheritedWidgetOfExactType<TvPresentationScope>()?.notifier?.active;
    return config==null||config.order('home').contains(slot)&&config.visible('home.$slot');}
  List<int> get _topTabs => !_pageVisible('tabs')?[]:[for(var i=0;i<(homeProvider.sectionTypeModel.result?.length ?? 0);i++)
    if(const {"home","movies","movie","tv shows","series"}.contains((homeProvider.sectionTypeModel.result![i].name ?? "").toLowerCase())) i];

  bool get _signedIn => (Constant.userID ?? '').trim().isNotEmpty;
  bool get _canBrowse =>
      _signedIn;
  List<shelf.Result> get _rows =>
      sectionDataProvider.sectionListModel.result ?? [];
  bool _supported(shelf.Result row) =>
      const {1, 2, 3, 4, 5, 6, 7, 8, 101, 102, 103}.contains(row.videoType);
  List<int> get _visibleRows => !_pageVisible('rails')?[]:[
        for (int i = 0; i < _rows.length; i++)
          if (_supported(_rows[i]) && _rows[i].videoType!=Constant.genresType && _rows[i].videoType!=Constant.languageType && (_rows[i].data?.isNotEmpty ?? false)) i
      ];
  String _rowKey(int i) => '${_rows[i].id ?? 'row-$i'}:${_rows[i].videoType}';
  List<Object?> _ids(int i) => _rows[i]
      .data!
      .map((item) => item.id == null
          ? null
          : '${item.videoType ?? _rows[i].videoType}:${item.id}')
      .toList();
  Duration get _motion => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : const Duration(milliseconds: 180);

  @override
  void initState() {
    super.initState();
    sectionDataProvider = context.read<SectionDataProvider>();
    homeProvider = context.read<HomeProvider>();
    _lastTab = homeProvider.selectedIndex;
    _lastSidebarMode = homeProvider.isSidebarExpanded;
    homeProvider.addListener(_onHomeChanged);
    sectionDataProvider.addListener(_onCatalogueChanged);
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_canBrowse) homeProvider.setTVBrowseFocus(-1, -1, showHero: true);
      else if(_visibleRows.isNotEmpty&&(homeProvider.showBanner||!_visibleRows.contains(homeProvider.homeFocusedIndex)))_selectRow(_visibleRows.first);
      if (homeProvider.isSidebarExpanded == 1) _requestBrowseFocus();
    });
  }

  void _requestBrowseFocus() {
    if (mounted &&
        ModalRoute.of(context)?.isCurrent != false &&
        homeProvider.isSidebarExpanded == 1) _contentFocusNode.requestFocus();
  }

  void _onHomeChanged() {
    // The shell may focus its page container after platform Back. Return input
    // to this canvas after focus has settled, without stealing it from routes.
    if (homeProvider.contentFocusNode.hasPrimaryFocus && homeProvider.isSidebarExpanded == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _requestBrowseFocus());
    }
    if (_lastTab != homeProvider.selectedIndex) {
      _lastTab = homeProvider.selectedIndex;
      _focusedShelf = null;
      _memory.clear();
      _artDwell?.cancel();
      _displayedScene = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients)
          _scrollController.jumpTo(0);
      });
    }
    final mode = homeProvider.isSidebarExpanded;
    if (_lastSidebarMode != mode) {
      _lastSidebarMode = mode;
      if (mode == 1)
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _requestBrowseFocus());
    }
    final row = homeProvider.homeFocusedIndex;
    if (_canBrowse &&
        row >= 0 &&
        row < _rows.length &&
        (_rows[row].data?.isNotEmpty ?? false)) {
      _focusedShelf = _rowKey(row);
      _memory.remember(
          _focusedShelf!, _ids(row), homeProvider.sectionItemFocusedIndex);
    }
    _queueScene();
  }

  void _onCatalogueChanged() {
    _queueScene();
    if (_catalogueSyncQueued) return;
    _catalogueSyncQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _catalogueSyncQueued = false;
      if (!mounted) return;
      final valid = _visibleRows;
      final row = valid.where((i) => _rowKey(i) == _focusedShelf).firstOrNull;
      if (!_canBrowse || valid.isEmpty) {
        homeProvider.setTVBrowseFocus(-1, -1, showHero: true);
      } else {
        final target = row ?? valid.first;
        if (row == null || target != homeProvider.homeFocusedIndex) {
          _selectRow(target);
        } else {
          homeProvider.setTVBrowseFocus(
              target, _memory.restore(_rowKey(target), _ids(target)),
              showHero: false);
        }
      }
    });
  }

  _Scene? _scene() {
    final row = homeProvider.homeFocusedIndex;
    if (_canBrowse && _visibleRows.isNotEmpty) {
      final selected=_visibleRows.contains(row)?row:_visibleRows.first;
      final data = _rows[selected].data ?? [];
      final index = homeProvider.sectionItemFocusedIndex.clamp(0,data.length-1);
      if (index >= 0 && index < data.length) {
        final item = data[index];
        final presentation = TvBrowsePresentation.forItem(item, _rows[selected].videoType);
        return _Scene(
            '${_rowKey(selected)}:${item.id}:$index',
            item.name ?? '',
            presentation.description,
            item.tvMetadata.posterArtwork ?? presentation.image,
            item.thumbnail ?? '',
            item.videoType ?? _rows[selected].videoType,
            item.isPremium == 1,
            item.isRent == 1,
            item.trailerUrl ?? '',
            item.trailerType ?? '', presentation.contain, item.tvMetadata.titleLogo ?? '',item.tvMetadata);
      }
    }
    if(_canBrowse)return null;
    final selected=homeProvider.sectionTypeModel.result;
    if(selected!=null&&homeProvider.selectedIndex<selected.length&&selected[homeProvider.selectedIndex].id!=0)return null;
    final banners = sectionDataProvider.sectionBannerModel.result ?? [];
    if (banners.isEmpty) return null;
    final item =
        banners[sectionDataProvider.currentBanner.clamp(0, banners.length - 1)];
    return _Scene(
        'hero:${item.id}',
        item.name ?? '',
        item.description ?? '',
        item.tvMetadata.posterArtwork ?? item.landscape ?? '',
        item.thumbnail ?? '',
        item.videoType,
        item.isPremium == 1,
        item.isRent == 1,
        item.trailerUrl ?? '',
        item.trailerType ?? '', false, item.tvMetadata.titleLogo ?? '',item.tvMetadata);
  }

  void _queueScene() {
    final next = _scene();
    if (next?.key == _displayedScene?.key &&
        next?.title == _displayedScene?.title &&
        next?.description == _displayedScene?.description &&
        next?.landscape == _displayedScene?.landscape &&
        next?.thumbnail == _displayedScene?.thumbnail &&
        next?.containArtwork == _displayedScene?.containArtwork &&
        next?.titleLogo == _displayedScene?.titleLogo &&
        next?.tags.toJson().toString()==_displayedScene?.tags.toJson().toString() &&
        next?.trailer == _displayedScene?.trailer &&
        next?.trailerType == _displayedScene?.trailerType) return;
    _artDwell?.cancel();
    _artDwell = Timer(const Duration(milliseconds: 120), () {
      if (mounted){setState((){
        final resolved=_scene();
        // Keep the last valid artwork only during transient catalogue loading.
        if(resolved!=null || !(homeProvider.loading||sectionDataProvider.loadingBanner))_displayedScene=resolved;
      });
        final scene=_displayedScene;if(_signedIn&&scene!=null)unawaited(TvPosterAffinity.instance.observe('${Constant.userID}:${Constant.userIsKid}',[scene.thumbnail,scene.landscape,scene.titleLogo]).catchError((Object _){}));if(_synopsisScroll.hasClients)_synopsisScroll.jumpTo(0);}
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 48) _loadMore();
  }

  Future<void> _loadMore() async {
    if (!_canBrowse ||
        _loadingMore ||
        sectionDataProvider.loadingSectionMore ||
        sectionDataProvider.sectionListModel.morePage != true) return;
    final tabs = homeProvider.sectionTypeModel.result ?? [];
    final index = homeProvider.selectedIndex;
    if (index < 0 || index >= tabs.length) return;
    _loadingMore = true;
    try {
      final id = tabs[index].id;
      await sectionDataProvider.getSectionList(id, id == 0 ? '1' : '2',
          isLoadMore: true);
    } finally {
      _loadingMore = false;
    }
  }

  Future<void> getTabData(int position) async {
    if (_retrying) return;
    setState(() => _retrying = true);
    try {
      var tabs = homeProvider.sectionTypeModel.result ?? [];
      if (position < 0 || position >= tabs.length) {
        await homeProvider.getSectionType();
        tabs = homeProvider.sectionTypeModel.result ?? [];
        position = homeProvider.homePageIndex;
        if (position < 0 || position >= tabs.length) return;
      }
      final id = tabs[position].id;
      await sectionDataProvider.loadCatalogue(id, id == 0 ? '1' : '2', includeShelves: _signedIn);
    } finally {
      if (mounted) setState(() => _retrying = false);
    }
  }

  Future<void> _activateTopTab(int index) async {
    if (_opening || _retrying) return;
    if (!_signedIn && index != homeProvider.homePageIndex) {
      Utils.openLogin(context:context,controller:widget._controller);return;
    }
    homeProvider.setTVHeaderFocus(false);
    if(index==homeProvider.selectedIndex)return;
    homeProvider.setSelectedTab(index);
    homeProvider.setTVBrowseFocus(-1,-1,showHero:true);
    widget._controller.selectIndex(index);
    sectionDataProvider.setTabPosition(index);
    await getTabData(index);
  }

  void _enterSidebar() {
    homeProvider.setTVHeaderFocus(false);
    homeProvider.setFocused(homeProvider.selectedIndex);
    homeProvider.setSidebarExpanded(0);
    homeProvider.setSidebarFocusNode();
  }

  void _selectRow(int row) {
    final item = _memory.restore(_rowKey(row), _ids(row));
    homeProvider.setTVBrowseFocus(row, item, showHero: false);
    _alignSelectedRow(row);
  }

  @override
  void didChangeDependencies(){
    super.didChangeDependencies();
    _alignSelectedRow(homeProvider.homeFocusedIndex);
  }

  void _alignSelectedRow(int row){
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients ||
          homeProvider.homeFocusedIndex != row || !_visibleRows.contains(row)) return;
      double offset = 0;
      for (final i in _visibleRows) {
        if (i == row) break;
        offset += _shelfLayout(_rows[i]).shelfHeight + _shelfHeaderHeight + 2 + _sectionGap;
      }
      final target=offset.clamp(0.0,_scrollController.position.maxScrollExtent);
      _scrollController.align(target,reducedMotion:_motion==Duration.zero);
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey)) return KeyEventResult.handled;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent)
      return KeyEventResult.ignored;
    final key = event.logicalKey;
    final activate = isTvActivate(key);
    if (activate && event is KeyRepeatEvent) return KeyEventResult.handled;
    if (homeProvider.isSidebarExpanded != 1 ||
        ModalRoute.of(context)?.isCurrent == false)
      return KeyEventResult.ignored;
    if(key==LogicalKeyboardKey.contextMenu||key==LogicalKeyboardKey.delete) {
      final row=homeProvider.homeFocusedIndex;
      if(row>=0&&row<_rows.length&&_rows[row].videoType==Constant.continueWatchType) {
        final data=_rows[row].data ?? [];
        final index=homeProvider.sectionItemFocusedIndex;
        if(index>=0&&index<data.length)_removeContinue(data[index]);
        return KeyEventResult.handled;
      }
    }
    if (_inTabs) {
      final tabs = _topTabs;
      if(tabs.isEmpty){homeProvider.setTVHeaderFocus(false);if(key==LogicalKeyboardKey.arrowLeft)_enterSidebar();return KeyEventResult.handled;}
      if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
        if (key == LogicalKeyboardKey.arrowLeft && _topTab == 0) { _enterSidebar(); }
        else { setState(() => _topTab = (_topTab + (key == LogicalKeyboardKey.arrowLeft ? -1 : 1)).clamp(0, tabs.length-1)); }
      } else if (isTvBack(key)) {
        if(homeProvider.selectedIndex != homeProvider.homePageIndex){Navigator.maybePop(context);}
        else {homeProvider.setTVHeaderFocus(false);}
      } else if (key == LogicalKeyboardKey.arrowDown) {
        homeProvider.setTVHeaderFocus(false);
        if(_visibleRows.isNotEmpty&&homeProvider.showBanner)_selectRow(_visibleRows.first);
      } else if (activate && tabs.isNotEmpty) {
        _activateTopTab(tabs[_topTab.clamp(0,tabs.length-1)]);
      }
      return KeyEventResult.handled;
    }
    if (isTvBack(key)) {
      if (_canBrowse && homeProvider.selectedIndex==homeProvider.homePageIndex) {
        Navigator.maybePop(context);return KeyEventResult.handled;
      }

      if (_canBrowse) {Navigator.maybePop(context);return KeyEventResult.handled;}
      return KeyEventResult.ignored;
    }
    final rows = _visibleRows;
    if(homeProvider.showBanner&&!_pageVisible('hero')){
      if(key==LogicalKeyboardKey.arrowLeft)_enterSidebar();
      else if(rows.isNotEmpty&&(key==LogicalKeyboardKey.arrowDown||key==LogicalKeyboardKey.arrowRight||activate))_selectRow(rows.first);
      else if(key==LogicalKeyboardKey.arrowUp&&_topTabs.isNotEmpty)homeProvider.setTVHeaderFocus(true);
      return KeyEventResult.handled;
    }
    if (!_canBrowse || homeProvider.showBanner || rows.isEmpty) {
      if (activate) {
        _activateHero();
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        if (_canBrowse && rows.isNotEmpty) _selectRow(rows.first);
        return KeyEventResult.handled;
      }
      final banners = _signedIn?[]:sectionDataProvider.sectionBannerModel.result ?? [];
      if (key == LogicalKeyboardKey.arrowLeft) {
        if (banners.isEmpty || sectionDataProvider.currentBanner <= 0)
          _enterSidebar();
        else
          sectionDataProvider.previousBanner(banners.length);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowRight) {
        if (banners.isNotEmpty) sectionDataProvider.nextBanner(banners.length);
        else if (_canBrowse && rows.isNotEmpty) _selectRow(rows.first);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp && _topTabs.isNotEmpty) {
        setState(() { _topTab=_topTabs.indexOf(homeProvider.selectedIndex).clamp(0,_topTabs.length-1); });
        homeProvider.setTVHeaderFocus(true);
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final row = homeProvider.homeFocusedIndex;
    final position = rows.indexOf(row);
    if (position < 0) {
      _selectRow(rows.first);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp) {
      if (position > 0) _selectRow(rows[position - 1]);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      if (position + 1 < rows.length)
        _selectRow(rows[position + 1]);
      else if (event is KeyDownEvent) _loadMore();
      return KeyEventResult.handled;
    }
    final items = _rows[row].data!;
    final item =
        homeProvider.sectionItemFocusedIndex.clamp(0, items.length - 1);
    if (key == LogicalKeyboardKey.arrowLeft) {
      if (item == 0)
        _enterSidebar();
      else
        homeProvider.setTVBrowseFocus(row, item - 1, showHero: false);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      homeProvider.setTVBrowseFocus(row, (item + 1).clamp(0, items.length - 1),
          showHero: false);
      return KeyEventResult.handled;
    }
    if (activate) {
      _activateItem(row, item);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _removeContinue(dynamic item) async {
    final confirmed=await showDialog<bool>(context:context,builder:(dialog)=>AlertDialog(
      shape:const RoundedRectangleBorder(),backgroundColor:const Color(0xff101820),
      content:Text('Remove from Continue Watching?',style:_type(14)),
      actions:[TextButton(onPressed:()=>Navigator.pop(dialog,false),child:const Text('Cancel')),
        TextButton(autofocus:true,onPressed:()=>Navigator.pop(dialog,true),child:const Text('Remove'))]));
    if(confirmed!=true||!mounted)return;
    final result=await ApiService().removeContinueWatching(item.id,item.videoType ?? 0,item.subVideoType ?? 0);
    if(!mounted)return;
    if(result.status==200)await getTabData(homeProvider.selectedIndex);
    else ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not remove this title. Try again.')));
  }

  Future<void> _activateHero() async {
    if (_opening ||
        _retrying ||
        homeProvider.loading ||
        sectionDataProvider.loadingBanner) return;
    if (!_signedIn) {
      Utils.openLogin(context: context, controller: widget._controller);
      return;
    }
    if(_visibleRows.isNotEmpty){
      final row=_visibleRows.contains(homeProvider.homeFocusedIndex)?homeProvider.homeFocusedIndex:_visibleRows.first;
      await _activateItem(row,homeProvider.sectionItemFocusedIndex.clamp(0,_rows[row].data!.length-1));
    }else{await getTabData(homeProvider.selectedIndex);}
  }

  Future<void> _activateItem(int row, int index) async {
    if (_opening) return;
    if (!_signedIn) { Utils.openLogin(context: context, controller: widget._controller); return; }
    final item = _rows[row].data![index];
    _opening = true;
    try {
      await openDetailPage(
          index,
          item.id ?? 0,
          item.subVideoType ?? 0,
          tvBrowseVideoType(_rows[row].videoType, item.videoType),
          item.typeId ?? 0,
          item.name ?? '');
    } finally {
      _opening = false;
    }
  }

  @override
  void dispose() {
    _artDwell?.cancel();
    _synopsisScroll.dispose();
    homeProvider.removeListener(_onHomeChanged);
    sectionDataProvider.removeListener(_onCatalogueChanged);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _contentFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: tvUiColor(context,'background',appBgColor),
        body: Focus(
            focusNode: _contentFocusNode,
            autofocus: true,
            onKeyEvent: _onKey,
            onFocusChange: homeProvider.setPageFocus,
            child: Consumer2<HomeProvider, SectionDataProvider>(
                builder: (context, home, sections, _) =>
                    _canvas(home, sections))),
      );

  TextStyle _type(double size,
          {Color color = white, FontWeight weight = FontWeight.w500}) =>
      TextStyle(fontFamily:'TvSans',fontSize:size,color:color,fontWeight:weight,height:1.18);

  Widget _canvas(HomeProvider home, SectionDataProvider sections) {
    final size = MediaQuery.sizeOf(context);
    if(_topTabs.isNotEmpty)_topTab=_topTab.clamp(0,_topTabs.length-1);
    final safeX = 40.0; // Sidebar overlays the stationary catalogue.
    final guest = !_canBrowse;
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 19.2;
    final browsing = !guest && !home.showBanner && _visibleRows.isNotEmpty;
    // The second shelf reclaims the entire hero and navigation header area.
    final compactBrowse = browsing && _visibleRows.indexOf(home.homeFocusedIndex) >= 1;
    final loading = _retrying || home.loading || sections.loadingBanner;
    final scene = browsing ? (_displayedScene ?? _scene()) : (_scene() ?? (loading ? _displayedScene : null));
    final focused = home.pageFocus && home.isSidebarExpanded == 1 && !browsing && !_inTabs;
    final action = scene == null
        ? (!_signedIn
            ? 'Sign in'
            : (_visibleRows.isEmpty ? 'Retry' : 'Browse titles'))
        : (!_signedIn ? 'Sign in to watch' : 'Play');
    final artworkIdentity = (scene?.key, scene?.titleLogo, scene?.tags.titleLogoFallback);
    _currentTitleArtwork = artworkIdentity;
    final hasRenderedTitle = scene != null && _renderedTitleArtwork == artworkIdentity;
    final titleArtwork = TvTitleArtwork(
      title: ContentTitleIdentity.parse(
        scene?.title ?? '', explicitPart: scene?.tags.part,
      ).title,
      logoUrl: scene?.titleLogo,
      fallbackUrl: scene?.tags.titleLogoFallback,
      textKey: const ValueKey('tv-scene-title'),
      onArtworkFrame: (available) {
        if (available == (_renderedTitleArtwork == artworkIdentity)) return;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || _currentTitleArtwork != artworkIdentity ||
              available == (_renderedTitleArtwork == artworkIdentity)) return;
          setState(() => _renderedTitleArtwork = available ? artworkIdentity : null);
        });
      },
    );
    final compactShelfTop = hasRenderedTitle ? .20 : .045;
    final infoHeight = size.height * (compactBrowse ? .14 : (guest ? .68 : .32));
    final bodySize = tvUiDimension(context,'body_size',(size.height*.020).clamp(12.0,16.0));
    final tabName=(home.sectionTypeModel.result?[home.selectedIndex].name ?? '').toLowerCase();
    final ambient=tabName.contains('movie')||tabName.contains('film')?const Color(0x509f4230):tabName.contains('show')||tabName.contains('series')?const Color(0x506944b8):const Color(0x500078a0);
    return TvConfiguredStack(page:'home',layers:{'hero':[
      ExcludeFocus(child: TvHeroBackdrop(image:scene?.landscape ?? '',fallback:scene?.thumbnail,trailer:scene?.trailer ?? '',trailerType:scene?.trailerType ?? '',previewEnabled:_signedIn&&home.isSidebarExpanded==1)),
      Positioned.fill(child:IgnorePointer(child:AnimatedContainer(duration:_motion,decoration:BoxDecoration(gradient:RadialGradient(center:Alignment.topLeft,radius:1.15,colors:[ambient,Colors.transparent]))))),
      if(home.isSidebarExpanded != 0) AnimatedPositioned(
          duration: _motion,
          curve: Curves.easeOutCubic,
          left: safeX + 8,
          top: size.height * (compactBrowse ? .035 : (guest ? .16 : .14)),
          width: size.width * .42,
          height: compactBrowse && !hasRenderedTitle ? 0 : infoHeight,
          child: ClipRect(
            clipBehavior: scene == null ? Clip.none : Clip.hardEdge,
            // Lay out the destination contents at full height during the move.
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minHeight: infoHeight,
              maxHeight: infoHeight,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                ConstrainedBox(constraints:BoxConstraints(maxHeight:size.height*.14),child:ExcludeFocus(child:titleArtwork)),
                if (scene != null && !compactBrowse) ...[
                  const SizedBox(height: 6),
                  TvContentBadges(metadata:scene.tags),
                  const SizedBox(height:6),
                  Expanded(child:ExcludeFocus(child:SingleChildScrollView(controller:_synopsisScroll,
                    child:Text(scene.description,key:const ValueKey('tv-scene-description'),softWrap:true,
                      style:tvReadableType(context,'home.description',size:bodySize))))),
                ] else if (scene == null && !compactBrowse) ...[
                  const SizedBox(height: 18),
                  Flexible(child:loading
                      ? Row(mainAxisSize:MainAxisSize.min,children:[
                          const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2,color:colorPrimary)),
                          const SizedBox(width:12),
                          Text('Loading your catalogue…',style:_type(bodySize,color:Colors.white70)),
                        ])
                      : Container(constraints:const BoxConstraints(maxWidth:440),padding:const EdgeInsets.symmetric(horizontal:18,vertical:15),decoration:BoxDecoration(color:const Color(0xBB11283C),borderRadius:BorderRadius.circular(14),border:Border.all(color:const Color(0x7751CFE9))),child:Row(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.wifi_off_rounded,color:Color(0xff69d7e8),size:27),const SizedBox(width:14),Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[Text('Featured titles need a refresh',style:_type(17,color:Colors.white,weight:FontWeight.w600)),const SizedBox(height:5),Text('Your library will appear when the connection returns.',style:_type(13,color:Colors.white70))]))]))),
                ],
                if (!browsing) ...[
                  const SizedBox(height: 8),
                  Semantics(
                      button: true,
                      focusable: true,
                      focused: focused,
                      label: action,
                      onTap: _activateHero,
                      child: ExcludeSemantics(
                          child: GestureDetector(
                              onTap: loading ? null : _activateHero,
                              child: TvGlassSurface(
                                  key: const ValueKey('tv-hero-action'),
                                  highlighted: focused,
                                  tint:Colors.transparent,
                                  borderWidth: 3,
                                  borderRadius: BorderRadius.zero,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (loading)
                                          const SizedBox(
                                              width: 20,
                                              height: 20,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: colorPrimaryDark))
                                        else
                                          Icon(
                                              guest
                                                  ? Icons.login_rounded
                                                  : Icons.play_arrow_rounded,
                                              color:
                                                  white,
                                              size: 22),
                                        const SizedBox(width: 8),
                                        Text(action,
                                            style: _type(bodySize,
                                                color: focused
                                                    ? appBgColor
                                                    : white,
                                                weight: FontWeight.w700)),
                                      ]))))),
                ],
              ])))),
      ],'tabs':[
      if (home.isSidebarExpanded != 0)
        Positioned(
          left: safeX + 8,
          top: size.height * .045,
          right: safeX,
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: compactBrowse ? 0.0 : 1.0),
            duration: _motion,
            // The title crosses the tab area as it moves down into place.
            builder: (context, progress, child) =>
                !compactBrowse && progress == 1 ? child! : const SizedBox.shrink(),
            child: Row(children:[
        for(final entry in _topTabs.indexed) Padding(padding:const EdgeInsets.only(right:12),child:Semantics(
          label:home.sectionTypeModel.result![entry.$2].name ?? '',button:true,focusable:true,
          focused:_inTabs && _topTab==entry.$1 && home.pageFocus,
          child:GestureDetector(onTap:(){_topTab=entry.$1;_contentFocusNode.requestFocus();_activateTopTab(entry.$2);},
            child:TvFocusHighlight(focused:_inTabs&&_topTab==entry.$1&&home.pageFocus,
              child:AnimatedContainer(duration:_motion,padding:const EdgeInsets.symmetric(horizontal:16,vertical:8),
                decoration:BoxDecoration(border:Border(bottom:BorderSide(color:home.selectedIndex==entry.$2?colorPrimary:Colors.transparent,width:2))),
                child:Text(home.sectionTypeModel.result![entry.$2].name ?? '',style:_type(13,
                  color:(_inTabs&&_topTab==entry.$1)||home.selectedIndex==entry.$2?Colors.white:Colors.white60,weight:FontWeight.w600)),
              ),
            ),
          ),
        )),
      ]))),
      ],'rails':[
      if (!guest && _visibleRows.isNotEmpty)
        AnimatedPositioned(
            duration: _motion,
            curve: Curves.easeOutCubic,
            top: compactBrowse ? size.height * compactShelfTop : size.height * (largeText ? .62 : .52),
            left: safeX + 8,
            right: 24,
            bottom: size.height * .025,
            child: ClipRect(child:_shelves())),
      if (guest && (sections.sectionBannerModel.result?.length ?? 0) > 1)
        Positioned(
            right: safeX,
            bottom: guest ? size.height * .08 : size.height * .47,
            child: Row(mainAxisSize:MainAxisSize.min,children:[for(var i=0;i<sections.sectionBannerModel.result!.length.clamp(0,5);i++)Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Container(width:i==sections.currentBanner?18:5,height:4,color:i==sections.currentBanner?Colors.white:Colors.white30))])),
    ]});
  }

  TvShelfLayout _shelfLayout(shelf.Result row) {
    final size = MediaQuery.sizeOf(context);
    return TvShelfLayout.home(size.width, size.height,
      configuredWidth: TvPresentationScope.of(context)==null ? null :
        tvUiDimension(context,'card_width',180).clamp(100.0,(size.width-100)/5-10)*1.2,
      captionHeight: 0);
  }

  double get _sectionGap => tvUiDimension(context, 'section_gap', 12).clamp(10.0,16.0).toDouble();

  double get _shelfHeaderHeight => (MediaQuery.textScalerOf(context).scale(
      tvUiDimension(context,'body_size',14))*1.2).clamp(18.0,96.0);

  Widget _shelves() {
    final rows = _visibleRows;
    final layout=_shelfLayout(_rows[rows.first]);
    return Stack(children:[ExcludeFocus(child:ListView.builder(
        key: const PageStorageKey('tv-shelves'),
        controller: _scrollController,
        physics: const NeverScrollableScrollPhysics(),
        cacheExtent: 400,
        itemExtent: _shelfLayout(_rows[rows.first]).shelfHeight + _shelfHeaderHeight + 2 + _sectionGap,
        padding: EdgeInsets.only(top: 4, bottom: MediaQuery.sizeOf(context).height * .70),
        itemCount:
            rows.length + (sectionDataProvider.loadingSectionMore ? 1 : 0),
        itemBuilder: (context, position) {
          if (position >= rows.length)
            return const SizedBox(
                height: 44,
                child:
                    Center(child: CircularProgressIndicator(strokeWidth: 2)));
          final index = rows[position];
          final row = _rows[index];
          final type = row.videoType == Constant.genresType
              ? 'ByCategory'
              : row.videoType == Constant.languageType
                  ? 'ByLanguage'
                  : row.videoType == Constant.channelType
                      ? 'ByChannel'
                      : 'Section';
          return SizedBox(
              key: ValueKey('shelf-${row.id}'),
              height: _shelfLayout(row).shelfHeight + _shelfHeaderHeight + 2 + _sectionGap,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: SizedBox(
                            height: _shelfHeaderHeight,
                            child: Text(row.title ?? '',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tvUiTextStyle(context,'home.section.${row.id}.title',_type(tvUiDimension(context,'body_size',14), weight: FontWeight.w600))))),
                    const SizedBox(height: 2),
                    LandscapeList(
                        key: ValueKey('tv-row-${row.id}'),
                        sectionDataList: row.data ?? [],
                        sectionData: row,
                        sectionPos: index,
                        dataFrom: 'Home',
                        dataType: type,
                        typeId: row.typeId ?? 0,
                        controller: widget._controller,
                        index: index),
                    SizedBox(height: _sectionGap),
                  ]));
        })),
      if (homeProvider.pageFocus && homeProvider.isSidebarExpanded == 1 &&
          !homeProvider.showBanner && !_inTabs)
        Positioned(left:12,top:4+_shelfHeaderHeight+2+8-8,width:layout.width+16,height:layout.height+12,
          child:IgnorePointer(child:TvFocusHighlight(key:const ValueKey('tv-home-fixed-anchor'),
            focused:true,radius:tvUiDimension(context,'corner_radius',12)+8,child:const SizedBox.expand(),
          )),
        ),
    ]);
  }

  Future<void> openDetailPage(int dataPos, int videoId, int subVideoType,
      int videoType, int typeId, String name) async {
    debugPrint("videoId ==========> $videoId");
    debugPrint("videoType ==========> $videoType");
    debugPrint("typeId ==========> $typeId");

    String? title = name;
    String? thumbnail;
    String? landscape;

    // Check if it is a section list item
    final section = sectionDataProvider;
    if (homeProvider.homeFocusedIndex >= 0 &&
        section.sectionListModel.result != null &&
        homeProvider.homeFocusedIndex <
            section.sectionListModel.result!.length) {
      final list =
          section.sectionListModel.result![homeProvider.homeFocusedIndex].data;
      if (list != null && dataPos >= 0 && dataPos < list.length) {
        final item = list[dataPos];
        title = item.name ?? title;
        thumbnail = item.thumbnail;
        landscape = item.landscape;
      }
    }

    // Check if it is a banner item
    if (title.isEmpty &&
        section.sectionBannerModel.result != null &&
        dataPos >= 0 &&
        dataPos < section.sectionBannerModel.result!.length) {
      final item = section.sectionBannerModel.result![dataPos];
      title = item.name;
      thumbnail = item.thumbnail;
      landscape = item.landscape;
    }

    if (!mounted) return;
    if (videoType == Constant.genresType ||
        videoType == Constant.languageType ||
        videoType == Constant.channelType) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) {
            return TVVideosByID(
              videoId,
              typeId,
              title ?? "",
              videoId,
              videoType == Constant.genresType
                  ? "ByCategory"
                  : videoType == Constant.languageType
                      ? "ByLanguage"
                      : videoType == Constant.channelType
                          ? "ByChannel"
                          : "",
              controller: widget._controller,
            );
          },
        ),
      );
    } else if (videoType == Constant.clipsContentType) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) {
            return TVShorts(
              videoId,
              subVideoType,
              videoType,
              typeId,
              controller: widget._controller,
            );
          },
        ),
      );
    } else {
      await Utils.openDetails(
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
    if (mounted) {
      _contentFocusNode.requestFocus();
      // The route remained mounted: retain both scroll controllers and selection.
      _queueScene();
    }
  }
}

class _Scene {
  final String key, title, description, landscape, thumbnail;
  final int? videoType;
  final bool premium, rental;
  final bool containArtwork;
  final String trailer, trailerType, titleLogo;
  final TvTileMetadata tags;
  const _Scene(
      this.key,
      this.title,
      this.description,
      this.landscape,
      this.thumbnail,
      this.videoType,
      this.premium,
      this.rental,
      this.trailer,
      this.trailerType, [this.containArtwork = false, this.titleLogo = '',this.tags=const TvTileMetadata()]);
}

