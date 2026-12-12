import 'package:enjogerere/widget/tv_poster_title_artwork.dart';
import 'package:enjogerere/utils/tv_remote_keys.dart';
import 'package:enjogerere/widget/tv_focus_highlight.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_card_tag.dart';
import 'package:enjogerere/widget/tv_dwell_focus.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/tv_focus_hero.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/utils/tv_readable_type.dart';
import 'package:enjogerere/utils/tv_anchor_scroll.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/model/content_title_identity.dart';
import 'package:flutter/services.dart';
/// A generic episode number is already painted on the card.
String tvMeaningfulEpisodeTitle(String? value){
  final title=value?.trim() ?? '';
  return RegExp(r'^(?:episode|ep\.?|e)?\s*\d+$',caseSensitive:false).hasMatch(title)?'':title;
}
class TvGridItem {
  final String id,title,image,subtitle,description;
  final String? vjName,titleLogo,tagSection,fallbackImage;
  final TvTileMetadata metadata;
  final int? episodeNumber;
  final bool containArtwork;
  final VoidCallback onPressed;
  final VoidCallback? onOptions;
  const TvGridItem({required this.id,required this.title,required this.image,this.subtitle='',this.description='',this.vjName,this.titleLogo,this.tagSection,this.fallbackImage,this.metadata=const TvTileMetadata(),this.episodeNumber,this.containArtwork=false,required this.onPressed,this.onOptions});
}
/// One focus owner, one stationary frame, content translation on both axes.
class TvCatalogueGrid extends StatefulWidget {
  final List<TvGridItem> items;
  final String presentationPage;
  final String? tagScreen;
  final bool cast,showHero,heroOnFocusOnly,externalBackdrop,dwellGlow,boundedRows;
  final int columns;
  final VoidCallback? onEnd,onExitLeft,onExitUp,onExitDown,onExitBack;
  final FocusNode? focusNode;
  final ValueChanged<int>? onIndexChanged;
  const TvCatalogueGrid({super.key,required this.items,this.presentationPage='catalogue',this.tagScreen,this.cast=false,this.showHero=true,this.heroOnFocusOnly=false,this.externalBackdrop=false,this.dwellGlow=false,this.boundedRows=false,this.columns=1,
    this.onEnd,this.focusNode,this.onIndexChanged,this.onExitLeft,this.onExitUp,this.onExitDown,this.onExitBack});
  @override State<TvCatalogueGrid> createState()=>_TvCatalogueGridState();
}
class _TvCatalogueGridState extends State<TvCatalogueGrid> {
  final _scroll=TvAnchorScroll(),_vertical=TvAnchorScroll();final _ownedFocus=FocusNode();
  FocusNode get _focus=>widget.focusNode ?? _ownedFocus;
  bool _alignQueued=false;String? _endRequest,_selectedId;
  int _index=0;double _extent=240,_rowExtent=180;bool _focused=false;
  int get _columns=>widget.columns.clamp(1,5);
  bool get _motionOff=>MediaQuery.disableAnimationsOf(context);
  void _align(){
    if(!mounted)return;
    _scroll.align((_columns==1?_index:_index%_columns)*_extent,reducedMotion:_motionOff);
    _vertical.align((_columns==1?0:_index~/_columns)*_rowExtent,reducedMotion:_motionOff);
  }
  void _queueAlign(){
    if(_alignQueued)return;_alignQueued=true;
    WidgetsBinding.instance.addPostFrameCallback((_){_alignQueued=false;if(mounted)_align();});
  }
  void _requestEnd(){
    if(widget.items.isEmpty||_index<widget.items.length-4){_endRequest=null;return;}
    final request='${widget.items.length}:${widget.items.last.id}';
    if(_endRequest==request)return;_endRequest=request;widget.onEnd?.call();
  }
  void _select(int index) {
    if(!mounted||widget.items.isEmpty)return;
    final next=index.clamp(0,widget.items.length-1);
    if(next==_index){_align();_requestEnd();return;}
    final item=widget.items[next];
    final neighbours=widget.items.skip(next+1).take(3).toList();
    setState((){_index=next;_selectedId=item.id;});_align();widget.onIndexChanged?.call(next);
    if(!mounted)return;
    TvImagePreloader.warm(this,context,[TvImageSpec(item.image,widget.cast?const Size(320,320):const Size(1280,720)),
      ...neighbours.map((e)=>TvImageSpec(e.image,widget.cast?const Size(320,320):const Size(320,180)))]);
    _requestEnd();
  }
  @override void didUpdateWidget(covariant TvCatalogueGrid old){
    super.didUpdateWidget(old);
    final previousIndex=_index;
    final previousId=_selectedId??(old.items.isEmpty?null:old.items[_index.clamp(0,old.items.length-1)].id);
    final byId=previousId==null?-1:widget.items.indexWhere((e)=>e.id==previousId);
    _index=widget.items.isEmpty?0:byId>=0?byId:_index.clamp(0,widget.items.length-1);
    _focused=_focus.hasFocus;
    final currentId=widget.items.isEmpty?null:widget.items[_index].id;
    _selectedId=currentId;
    if(old.items.length!=widget.items.length||old.items.lastOrNull?.id!=widget.items.lastOrNull?.id)_endRequest=null;
    if(currentId!=null&&(previousId!=currentId||previousIndex!=_index)){
      final expectedId=currentId;
      WidgetsBinding.instance.addPostFrameCallback((_){
        if(mounted&&widget.items.isNotEmpty&&widget.items[_index.clamp(0,widget.items.length-1)].id==expectedId)widget.onIndexChanged?.call(_index);
      });
    }
    _queueAlign();
  }
  @override void dispose(){TvImagePreloader.cancel(this);_scroll.dispose();_vertical.dispose();_ownedFocus.dispose();super.dispose();}
  KeyEventResult _boundary(VoidCallback? callback){
    if(callback==null)return KeyEventResult.ignored;callback();return KeyEventResult.handled;
  }
  KeyEventResult _key(FocusNode _,KeyEvent event){
    if(ModalRoute.of(context)?.isCurrent==false)return KeyEventResult.ignored;
    if(!tvRemotePress(event))return event is KeyRepeatEvent&&(isTvActivate(event.logicalKey)||isTvBack(event.logicalKey))?KeyEventResult.handled:KeyEventResult.ignored;
    final key=event.logicalKey;
    if(isTvBack(key))return _boundary(widget.onExitBack);
    if(widget.items.isEmpty){
      if(key==LogicalKeyboardKey.arrowLeft)return _boundary(widget.onExitLeft);
      if(key==LogicalKeyboardKey.arrowUp)return _boundary(widget.onExitUp);
      if(key==LogicalKeyboardKey.arrowDown)return _boundary(widget.onExitDown);
      return KeyEventResult.ignored;
    }
    _index=_index.clamp(0,widget.items.length-1);
    if(isTvArrow(key)){
      if(_columns==1){
        if(key==LogicalKeyboardKey.arrowUp)return _boundary(widget.onExitUp);
        if(key==LogicalKeyboardKey.arrowDown)return _boundary(widget.onExitDown);
        if(key==LogicalKeyboardKey.arrowLeft&&_index==0)return _boundary(widget.onExitLeft);
        _select(_index+(key==LogicalKeyboardKey.arrowLeft?-1:1));
      }else{
        final next=tvGridDestination(index:_index,count:widget.items.length,columns:_columns,direction:key);
        if(next!=null)_select(next);
        else if(key==LogicalKeyboardKey.arrowLeft)return _boundary(widget.onExitLeft);
        else if(key==LogicalKeyboardKey.arrowUp)return _boundary(widget.onExitUp);
        else if(key==LogicalKeyboardKey.arrowDown)return _boundary(widget.onExitDown);
        else _requestEnd();
      }
    }else if(key==LogicalKeyboardKey.contextMenu||key==LogicalKeyboardKey.delete){
      final action=widget.items[_index].onOptions;if(action==null)return KeyEventResult.ignored;action();
    }else if(isTvActivate(key)){widget.items[_index].onPressed();}
    else return KeyEventResult.ignored;
    return KeyEventResult.handled;
  }
  @override Widget build(BuildContext context) {
    if(widget.items.isEmpty)return Focus(focusNode:_focus,autofocus:widget.focusNode==null,onKeyEvent:_key,
      child:const Center(child:Text('No titles available',style:TextStyle(color:Colors.white60,fontSize:14))));
    final item=widget.items[_index.clamp(0,widget.items.length-1)];
    _selectedId=item.id;
    return LayoutBuilder(builder:(context,bounds) {
      final config=TvPresentationScope.of(context),gap=tvUiDimension(context,'rail_gap',6);
      final width=widget.cast?150.0:_columns>1?((bounds.maxWidth-(_columns-1)*gap)/_columns).clamp(1.0,double.infinity):
        config==null?(bounds.maxWidth*.22).clamp(160.0,280.0):tvUiDimension(context,'card_width',180);
      final artHeight=widget.cast?width:width*9/16;
      // Catalogue cards are artwork-only; episode numbers and part markers remain.
      final height=artHeight;
      final extent=width+gap,rowExtent=height+gap;
      if(extent!=_extent||rowExtent!=_rowExtent){_extent=extent;_rowExtent=rowExtent;_queueAlign();}
      final hero=widget.showHero&&(!widget.heroOnFocusOnly||_focused);
      // Episode details use their actual text height, not the catalogue hero's
      // 45% viewport reservation. Keep the episode rail immediately below.
      final episodeRail=widget.presentationPage=='episodes';
      final top=hero?(episodeRail?(bounds.maxHeight*.34).clamp(116.0,142.0).toDouble():bounds.maxHeight*.45):0.0;
      Widget card(int i){
        final entry=widget.items[i];
        return Semantics(button:true,label:entry.episodeNumber!=null&&tvMeaningfulEpisodeTitle(entry.title).isEmpty?'Episode ${entry.episodeNumber}':entry.title,focused:_focused&&i==_index,onTap:(){_select(i);_focus.requestFocus();entry.onPressed();},
          child:GestureDetector(onTap:(){_select(i);_focus.requestFocus();entry.onPressed();},child:SizedBox(width:width,height:height,
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              SizedBox(key:ValueKey('tv-catalogue-card-${entry.id}:$i'),width:width,height:artHeight,child:Padding(padding:EdgeInsets.zero,
                child:ClipRRect(borderRadius:BorderRadius.circular(widget.cast?width:tvUiDimension(context,'corner_radius',12)),child:Stack(fit:StackFit.expand,children:[MyNetworkImage(imageUrl:widget.cast?entry.image:(config?.artwork('content.${entry.id.replaceAll(':','.')}') ?? entry.metadata.posterArtwork ?? entry.image),
                  fallbackUrl:widget.presentationPage=='search_results' ? (entry.fallbackImage ?? entry.image) : entry.image,fit:entry.containArtwork?BoxFit.contain:BoxFit.cover,imgWidth:width,imgHeight:artHeight,shape:widget.cast?BoxShape.circle:null),
                  if(!widget.cast&&entry.episodeNumber==null)TvPosterTitleArtwork(url:entry.titleLogo ?? entry.metadata.titleLogo,fallback:entry.metadata.titleLogoFallback),
                  if(entry.episodeNumber==null&&!widget.cast)TvPartMarker(metadata:entry.metadata),
                  TvCardTag(metadata:entry.metadata,focused:_focused&&i==_index,screen:widget.tagScreen ?? widget.presentationPage,section:entry.tagSection,reservedBottom:entry.episodeNumber!=null?38:0,content:entry.id.contains(':')?'${entry.id.startsWith('2:')?'series':'movie'}.${entry.id.split(':').last}':widget.presentationPage=='episodes'?'episode.${entry.id}':null),
                  if(entry.episodeNumber!=null)Positioned(left:8,bottom:8,child:DecoratedBox(
                    key:ValueKey('tv-episode-number-${entry.id}'),decoration:const BoxDecoration(color:Color(0xcc08101b)),
                    child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),child:Text('${entry.episodeNumber}',
                      style:tvUiTextStyle(context,'episodes.episode.${entry.id}.number',GoogleFonts.inter(color:Colors.white,fontSize:16,fontWeight:FontWeight.w700)))))),
                ])))),
            ]))));
      }
      Widget content= _columns==1?ListView.builder(key:const ValueKey('tv-catalogue-scroll'),controller:_scroll,
        scrollDirection:Axis.horizontal,physics:const NeverScrollableScrollPhysics(),padding:EdgeInsets.only(right:bounds.maxWidth-width),itemExtent:_extent,
        itemCount:widget.items.length,itemBuilder:(_,i)=>Padding(padding:EdgeInsets.only(right:gap),child:card(i))):
        SingleChildScrollView(controller:_scroll,scrollDirection:Axis.horizontal,physics:const NeverScrollableScrollPhysics(),
          child:SizedBox(width:bounds.maxWidth+(_columns-1)*_extent,child:ListView.builder(key:const ValueKey('tv-catalogue-scroll'),controller:_vertical,
            physics:const NeverScrollableScrollPhysics(),padding:EdgeInsets.only(bottom:bounds.maxHeight),itemExtent:_rowExtent,
            itemCount:(widget.items.length/_columns).ceil(),itemBuilder:(_,row)=>Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
              for(var col=0;col<_columns;col++)if(row*_columns+col<widget.items.length)Padding(padding:EdgeInsets.only(right:gap),child:card(row*_columns+col)),
            ]))));
      content=GestureDetector(onHorizontalDragCancel:(){_scroll.dragging=false;_align();},onVerticalDragCancel:(){_vertical.dragging=false;_align();},onHorizontalDragUpdate:(d)=>_scroll.drag(d.delta.dx),onHorizontalDragEnd:(_){
          final col=_scroll.settle(_extent,_columns==1?widget.items.length:_columns);
          _select(_columns==1?col:(_index~/_columns)*_columns+col);
        },onVerticalDragUpdate:_columns==1?null:(d)=>_vertical.drag(d.delta.dy),onVerticalDragEnd:_columns==1?null:(_){
          final row=_vertical.settle(_rowExtent,(widget.items.length/_columns).ceil());_select(row*_columns+_index%_columns);
        },child:ExcludeFocus(child:content));
      if(episodeRail) {
        final meaningfulTitle=tvMeaningfulEpisodeTitle(item.title);
        return Focus(focusNode:_focus,autofocus:widget.focusNode==null,onKeyEvent:_key,
          onFocusChange:(v){if(mounted&&_focused!=v)setState(()=>_focused=v);},
          child:TvConfiguredStack(page:widget.presentationPage,layers:{
            'hero':[if(!widget.externalBackdrop)TvArtworkBackdrop(image:item.image)],
            'rail':[Positioned.fill(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              if(hero)...[
                if(meaningfulTitle.isNotEmpty)
                  Text(meaningfulTitle,maxLines:2,overflow:TextOverflow.ellipsis,
                    style:tvUiTextStyle(context,'episodes.episode.${item.id}.title',
                      const TextStyle(fontFamily:'TvSans',fontSize:22,fontWeight:FontWeight.w700,color:Colors.white))),
                if(item.description.isNotEmpty)Padding(
                  padding:EdgeInsets.only(top:meaningfulTitle.isNotEmpty?5:0),
                  child:Text(item.description,maxLines:2,overflow:TextOverflow.ellipsis,
                    style:tvReadableType(context,'episodes.episode.${item.id}.description',size:13))),
                const SizedBox(height:10),
              ],
              SizedBox(key:const ValueKey('tv-episode-poster-rail'),height:height,
                child:Stack(children:[
                  Positioned.fill(child:content),
                  if(_focused)Positioned(left:0,top:0,width:width,height:artHeight,
                    child:IgnorePointer(child:TvFocusHighlight(
                      key:const ValueKey('tv-catalogue-fixed-anchor'),focused:true,
                      radius:tvUiDimension(context,'corner_radius',12),child:const SizedBox.expand()))),
                ])),
            ]))],
          }));
      }
      return Focus(focusNode:_focus,autofocus:widget.focusNode==null,onKeyEvent:_key,onFocusChange:(v){if(mounted&&_focused!=v)setState(()=>_focused=v);},
        child:TvConfiguredStack(page:widget.presentationPage,layers:{'hero':[
          if(hero)TvFocusHero(fullscreen:true,infoHeight:(episodeRail?top-8:(_columns==1?bounds.maxHeight-height-20:top-8)).clamp(0.0,bounds.maxHeight).toDouble(),showTextFallback:item.episodeNumber!=null&&tvMeaningfulEpisodeTitle(item.title).isNotEmpty,paintBackground:!widget.externalBackdrop,title:item.episodeNumber!=null?tvMeaningfulEpisodeTitle(item.title):ContentTitleIdentity.parse(item.title,explicitPart:item.metadata.part).title,titleLogo:item.episodeNumber!=null?null:(item.titleLogo ?? item.metadata.titleLogo),tags:item.episodeNumber!=null?const TvTileMetadata():item.metadata,descriptionBinding:widget.presentationPage=='episodes'?'episodes.episode.${item.id}.description':'${widget.presentationPage}.description',image:item.image,portrait:widget.cast,metadata:item.subtitle,description:item.description),
        ],'rail':[
          Positioned(left:0,right:0,top:episodeRail?top:(_columns>1?top:null),bottom:episodeRail?null:12,height:episodeRail?height:(_columns==1?height:null),
            child:Stack(children:[
              Positioned.fill(child:content),
              if(_focused) Positioned(left:0,top:0,width:width,height:artHeight,
                child:IgnorePointer(child:TvFocusHighlight(
                  key:const ValueKey('tv-catalogue-fixed-anchor'),focused:true,circular:widget.cast,
                  radius:tvUiDimension(context,'corner_radius',12),child:const SizedBox.expand(),
                )),
              ),
            ]),
          ),
        ]}));
    });
  }
}
