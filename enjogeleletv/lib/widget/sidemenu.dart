import 'tv_focus_highlight.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/sectiondataprovider.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

/// One remote-focus owner for the overlay rail. Right/Back dismiss without
/// activating the highlighted destination or losing the originating title.
class SideMenu extends StatefulWidget {
  final SidebarXController controller;
  final bool isExpanded;
  const SideMenu(
      {super.key, required this.controller, required this.isExpanded});
  @override
  State<SideMenu> createState() => _SideMenuState();
}

class _SideMenuState extends State<SideMenu> {
  late HomeProvider home;
  late SectionDataProvider sections;
  final FocusNode _focus = FocusNode(debugLabel: 'TV navigation');
  final ScrollController _scroll = ScrollController();
  bool _activating = false;
  int? _lastMode;
  List<int> get _entries {
    final types=home.sectionTypeModel.result ?? [];
    final signedIn=(Constant.userID ?? '').trim().isNotEmpty;
    final names=widget.isExpanded
      ? ['Search','Home','My Profile',if(signedIn)...['Watchlist','Store','Subscribe','Subscription'] else 'Login']
      : ['Search','Home','My Profile',if(!signedIn)'Login'];
    return [for(final name in names)for(var i=0;i<types.length;i++)if(types[i].name==name)i];
  }

  @override
  void initState() {
    super.initState();
    home = context.read<HomeProvider>();
    sections = context.read<SectionDataProvider>();
    _lastMode = home.isSidebarExpanded;
    home.addListener(_onHomeChanged);
    widget.controller.addListener(_onControllerChanged);
    if (widget.isExpanded)
      WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());
  }

  void _takeFocus() {
    if (!mounted ||
        home.isSidebarExpanded != 0 ||
        ModalRoute.of(context)?.isCurrent == false) return;
    if (!_entries.contains(home.isTypeFocused))
      home.setFocused(_entries.isEmpty?-1:_entries.first);
    _focus.requestFocus();
    _ensureVisible();
  }

  void _onHomeChanged() {
    if (_lastMode == home.isSidebarExpanded) return;
    _lastMode = home.isSidebarExpanded;
    if (_lastMode == 0)
      WidgetsBinding.instance.addPostFrameCallback((_) => _takeFocus());
  }

  void _onControllerChanged() {
    if(!mounted)return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    if (!_activating && home.selectedIndex != widget.controller.selectedIndex)
      _activate(widget.controller.selectedIndex);
  }

  void _close() {
    home.setSidebarExpanded(1);
    home.setContentFocusNode();
  }

  void _ensureVisible() {
    if (!mounted || !_scroll.hasClients || !_scroll.position.hasContentDimensions) return;
    final index = _entries.indexOf(home.isTypeFocused);
    if (index < 0) return;
    final start = index * 44.0;
    final end = start + 44;
    final position = _scroll.position;
    final offset = start < position.pixels
        ? start
        : end > position.pixels + position.viewportDimension
            ? end - position.viewportDimension
            : position.pixels;
    final target=offset.clamp(0.0,position.maxScrollExtent);
    if(MediaQuery.disableAnimationsOf(context)){_scroll.jumpTo(target);}
    else {_scroll.animateTo(target,duration:const Duration(milliseconds:140),curve:Curves.easeOutCubic);}
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if(ModalRoute.of(context)?.isCurrent==false)return KeyEventResult.ignored;
    if (event is KeyRepeatEvent && !isTvArrow(event.logicalKey)) return KeyEventResult.handled;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent)
      return KeyEventResult.ignored;
    if (home.isSidebarExpanded != 0) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.goBack ||
        key == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft) return KeyEventResult.handled;
    final entries = _entries;
    if (entries.isEmpty) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.arrowDown ||
        key == LogicalKeyboardKey.arrowUp) {
      final current = entries.indexOf(home.isTypeFocused);
      final next = (current + (key == LogicalKeyboardKey.arrowDown ? 1 : -1))
          .clamp(0, entries.length - 1);
      home.setFocused(entries[next]);
      _ensureVisible();
      return KeyEventResult.handled;
    }
    if (isTvActivate(key)) {
      if (event is KeyDownEvent) _activate(home.isTypeFocused);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _activate(int index) async {
    final items = home.sectionTypeModel.result ?? [];
    if (_activating || index < 0 || index >= items.length) return;
    final name = items[index].name ?? '';
    if (name == 'Login' || ((Constant.userID ?? '').trim().isEmpty && !const {'Home', 'Settings','My Profile'}.contains(name))) {
      _close();
      Utils.openLogin(context: context, controller: widget.controller);
      return;
    }
    if (name == 'Genres & Languages') return;
    if (index == home.selectedIndex) {
      _close();
      return;
    }
    _activating = true;
    final alreadyLoaded = sections.lastTabPosition == index &&
        (sections.sectionListModel.result?.isNotEmpty ?? false);
    home.setSelectedTab(index);
    home.setTVBrowseFocus(-1, -1, showHero: true);
    widget.controller.selectIndex(index);
    final isBrowse = !const {
      'Search',
      'My Profile',
      'Subscribe',
      'Subscription',
      'Watchlist',
      'Store',
      'Settings'
    }.contains(name);
    _close();
    _activating = false;
    if (isBrowse && !alreadyLoaded) {
      sections.setTabPosition(index);
      final id = items[index].id;
      await sections.loadCatalogue(id, id == 0 ? '1' : '2');
    }
  }

  IconData _icon(String name) => switch (name) {
        'Home' => Icons.home_rounded,
        'Search' => Icons.search_rounded,
        'Movies' || 'Movie' || 'Films' => Icons.movie_outlined,
        'TV Shows' || 'TV Show' || 'Series' => Icons.live_tv_outlined,
        'Channels' => Icons.live_tv_rounded,
        'My Profile' => Icons.account_circle_outlined,
        'Subscribe' || 'Subscription' => Icons.workspace_premium_outlined,
        'Watchlist' => Icons.bookmark_border_rounded,
        'Store' => Icons.local_movies_outlined,
        'Settings' => Icons.settings_outlined,
        'Login' => Icons.login_rounded,
        _ => Icons.video_library_outlined,
      };

  @override
  void dispose() {
    home.removeListener(_onHomeChanged);
    widget.controller.removeListener(_onControllerChanged);
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context)=>Focus(focusNode:_focus,onKeyEvent:_onKey,onFocusChange:(_){if(mounted)setState((){});},
    child:Consumer<HomeProvider>(builder:(context,provider,_) {
      final expanded=widget.isExpanded;
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        if(!expanded) const Spacer(),
        if(expanded) const SizedBox(height:12),
        Flexible(flex:expanded?1:0,fit:expanded?FlexFit.tight:FlexFit.loose,child:ExcludeFocus(child:ListView.builder(controller:_scroll,itemExtent:expanded?44:32,
          shrinkWrap:!expanded,padding:EdgeInsets.only(top:expanded?12:0),itemCount:_entries.length,itemBuilder:(context,position) {
            final index=_entries[position],name=home.sectionTypeModel.result![index].name ?? '';
            final focused=expanded&&_focus.hasFocus&&ModalRoute.of(context)?.isCurrent!=false&&home.isTypeFocused==index;
            final selected=home.selectedIndex==index;
            return Semantics(button:true,label:name,focused:focused,selected:selected,onTap:()=>_activate(index),
              child:GestureDetector(onTap:(){home.setFocused(index);_focus.requestFocus();_activate(index);},child:Padding(padding:EdgeInsets.symmetric(horizontal:expanded?12:0),child:Row(mainAxisAlignment:expanded?MainAxisAlignment.start:MainAxisAlignment.center,children:[
                SizedBox(width:expanded?20:14,child:Icon(_icon(name),size:expanded?20:14,color:focused?Colors.white:selected?const Color(0xffb6e7ff):Colors.white54)),
                if(expanded)...[const SizedBox(width:10),Expanded(child:Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:'TvSans',height:1.18,
                  color:focused?Colors.white:Colors.white60,fontSize:focused?15:13,fontWeight:focused?FontWeight.w600:FontWeight.w400)))],
              ]))));
          }))),
        if(!expanded) const Spacer(),
      ]);
    }));
}
