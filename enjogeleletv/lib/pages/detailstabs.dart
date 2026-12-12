import 'package:enjogerere/widget/tv_focus_hero.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:flutter/services.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_cast_destination.dart';
import 'package:enjogerere/pages/tvvideosbyid.dart';
import 'package:enjogerere/model/sectiondetailmodel.dart' as related;
import 'package:enjogerere/provider/homeprovider.dart';
import 'package:enjogerere/provider/showdetailsprovider.dart';
import 'package:enjogerere/provider/videodetailsprovider.dart';
import 'package:enjogerere/widget/episodebyseason.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:sidebarx/sidebarx.dart';

enum DetailsTab { seasonsList, moreLikeThis, castCrew }

class TabItems extends StatefulWidget {
  final int pageId, tabId, videoId, subVideoType, videoType, typeId;
  final int initialCastIndex;
  final SidebarXController controller;
  const TabItems(
      {super.key,
      required this.pageId,
      required this.tabId,this.initialCastIndex=0,
      required this.videoId,
      required this.subVideoType,
      required this.videoType,
      required this.typeId,
      required this.controller});
  @override
  State<TabItems> createState() => _TabItemsState();
}

class _TabItemsState extends State<TabItems> {
  late DetailsTab _tab;
  late HomeProvider _home;
  VideoDetailsProvider? _movie;
  ShowDetailsProvider? _show;
  bool _opening = false;int _relatedIndex=0;String _castImage='';
  final _tabsFocus=FocusNode();
  final _relatedFocus=FocusNode();
  final _backFocus=FocusNode();
  int _previousMode = 5;
  @override
  void initState() {
    super.initState();
    _home = context.read<HomeProvider>();
    _previousMode = _home.isSidebarExpanded;
    _tab = widget.tabId == 2
        ? DetailsTab.castCrew
        : widget.tabId == 3
            ? DetailsTab.seasonsList
            : DetailsTab.moreLikeThis;
    if (widget.pageId == 1) {
      _movie = context.read<VideoDetailsProvider>();
      _movie!.getRelatedDetails(
          widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    } else {
      _show = context.read<ShowDetailsProvider>();
      _show!.getRelatedDetails(
          widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _home.setSidebarExpanded(6);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _home.setSidebarExpanded(_previousMode));
    _tabsFocus.dispose();_relatedFocus.dispose();_backFocus.dispose();super.dispose();
  }

  Future<void> _open(related.Result item) async {
    if (_opening) return;
    _opening = true;
    final focus = FocusManager.instance.primaryFocus;
    try {
      await Utils.openDetails(
          context: context,
          controller: widget.controller,
          videoId: item.id ?? 0,
          subVideoType: item.subVideoType ?? 0,
          videoType: item.videoType ?? 0,
          typeId: item.typeId ?? 0,
          title: item.name,
          thumbnail: item.thumbnail,
          landscape: item.landscape);
    } finally {
      _opening = false;
      if (mounted && focus?.context != null) focus!.requestFocus();
    }
  }

  void _loadMore() {
    if (_movie != null && !_movie!.loadMore && _movie!.morePage) {
      _movie!.loadMoreRelated(
          widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    }
    if (_show != null && !_show!.loadMore && _show!.morePage) {
      _show!.loadMoreRelated(
          widget.typeId, widget.videoType, widget.videoId, widget.subVideoType);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _movie ?? _show!,
      builder: (context, _) {
        final detail = _movie?.contentDetailModel.result?.firstOrNull ??
            _show?.contentDetailModel.result?.firstOrNull;
        final size = MediaQuery.sizeOf(context);
        // A selected title must not recommend itself. Distinct part/VJ IDs remain.
        final currentKind=(widget.subVideoType==1||widget.subVideoType==2)
            ?widget.subVideoType:widget.videoType;
        final items = (_movie?.relatedList ?? _show?.relatedList ?? <related.Result>[])
            .where((candidate){
              final kind=(candidate.subVideoType==1||candidate.subVideoType==2)
                  ?candidate.subVideoType:candidate.videoType;
              return candidate.id!=widget.videoId || kind!=currentKind;
            }).toList();
        return Scaffold(
            backgroundColor: tvUiColor(context,'background',appBgColor),
            body:Stack(fit:StackFit.expand,children:[TvArtworkBackdrop(image:_tab==DetailsTab.castCrew?_castImage:
              _tab==DetailsTab.seasonsList?tvFirstArtwork([detail?.landscape,detail?.thumbnail]):items.isEmpty?'':tvFirstArtwork([items[_relatedIndex.clamp(0,items.length-1)].landscape,items[_relatedIndex.clamp(0,items.length-1)].thumbnail])),SafeArea(
                child: Padding(
              padding: EdgeInsets.symmetric(
                  horizontal: size.width * .05, vertical: size.height * .05),
              child: FocusTraversalGroup(
                  policy: ReadingOrderTraversalPolicy(),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Focus(focusNode:_tabsFocus,onKeyEvent:(_,event){if(event is KeyDownEvent&&event.logicalKey==LogicalKeyboardKey.arrowDown&&_tab==DetailsTab.moreLikeThis){_relatedFocus.requestFocus();return KeyEventResult.handled;}return KeyEventResult.ignored;},child:Row(children: [
                          TvActionButton(
                              label: 'Back',focusNode:_backFocus,
                              icon: Icons.arrow_back_rounded,
                              onPressed: () => Navigator.maybePop(context)),
                          if (widget.pageId == 2)
                            TvActionButton(
                                label: 'Episodes',
                                selected: _tab == DetailsTab.seasonsList,
                                autofocus: _tab == DetailsTab.seasonsList,
                                onPressed: () => setState(
                                    () => _tab = DetailsTab.seasonsList)),
                          TvActionButton(
                              label: 'Customers also watched',
                              selected: _tab == DetailsTab.moreLikeThis,
                              autofocus: _tab == DetailsTab.moreLikeThis,
                              onPressed: () => setState(
                                  () => _tab = DetailsTab.moreLikeThis)),
                          const SizedBox(width:12),
                          TvActionButton(
                              label: 'Cast',
                              selected: _tab == DetailsTab.castCrew,
                              autofocus: _tab == DetailsTab.castCrew,
                              onPressed: () =>
                                  setState(() => _tab = DetailsTab.castCrew)),
                        ])),
                        const SizedBox(height: 12),
                        Expanded(
                            child: switch (_tab) {
                          DetailsTab.moreLikeThis => (_movie?.loading ??
                                      _show?.loading ??
                                      false) &&
                                  items.isEmpty
                              ? const Center(child: CircularProgressIndicator())
                              : TvCatalogueGrid(
                                  key: const PageStorageKey('related-grid'),tagScreen:'details',
                                  focusNode:_relatedFocus,externalBackdrop:true,onIndexChanged:(i)=>setState(()=>_relatedIndex=i),
                                  onExitUp:()=>_backFocus.requestFocus(),onExitBack:()=>Navigator.maybePop(context),
                                  onEnd: _loadMore,
                                  items: [
                                      for (final item in items)
                                        TvGridItem(
                                            id: '${item.videoType}:${item.id}',
                                            title: item.name ?? '',vjName:item.tvMetadata.vjName,titleLogo:item.tvMetadata.titleLogo,metadata:item.tvMetadata,
                                            description: item.description ?? '',
                                            image: (item.landscape?.isNotEmpty ?? false) ? item.landscape! : (item.thumbnail ?? ''),
                                            onPressed: () => _open(item))
                                    ]),
                          DetailsTab.castCrew => TvCastDestination(people:detail?.cast ?? [],initialPerson:widget.initialCastIndex,controller:widget.controller,externalBackdrop:true,onExitUp:()=>_backFocus.requestFocus(),
                            onBackdropChanged:(image){if(mounted)setState(()=>_castImage=image);}),
                          DetailsTab.seasonsList => detail == null ||
                                  detail.season?.isEmpty != false
                              ? const Center(
                                  child: Text('Episodes are not available yet.',
                                      style: TextStyle(color: Colors.white70)))
                              : EpisodeBySeason(
                                      widget.videoId,
                                      widget.typeId,
                                      widget.subVideoType,
                                      _show!.seasonPos,
                                      detail.season,
                                      detail,
                                      controller: widget.controller,externalBackdrop:true),
                        }),
                      ])),
            ))]));
      });
  void _openCast(int id, String name) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => _castRoute(id, name)));
  }

  Widget _castRoute(int id, String name) =>
      TVVideosByID(id, widget.typeId, name, id, 'ByCast',
          controller: widget.controller);
}

