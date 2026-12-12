import 'package:enjogerere/widget/tv_cast_portrait.dart';
import 'package:enjogerere/utils/tv_anchor_scroll.dart';
import 'dart:async';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/model/videobyidmodel.dart' as credits;
import 'package:enjogerere/utils/constant.dart';
import 'package:enjogerere/utils/utils.dart';
import 'package:enjogerere/webservice/apiservices.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/tv_catalogue_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sidebarx/sidebarx.dart';
class TvCastDestination extends StatefulWidget{
  final List<Cast> people;final SidebarXController controller;final int initialPerson;
  final Future<credits.VideoByIdModel> Function(int,int)? loader;
  final bool externalBackdrop;final ValueChanged<String>? onBackdropChanged;final VoidCallback? onExitUp;
  const TvCastDestination({super.key,required this.people,required this.controller,this.initialPerson=0,this.loader,this.externalBackdrop=false,this.onBackdropChanged,this.onExitUp});
  @override State<TvCastDestination> createState()=>_TvCastDestinationState();
}
class _TvCastDestinationState extends State<TvCastDestination>{
  int _person=0,_movie=0,_generation=0,_page=1;bool _loading=false,_more=false,_opening=false;
  String? _error;List<credits.Result> _credits=[];
  final _peopleFocus=FocusNode(),_filmsFocus=FocusNode();final _scroll=TvAnchorScroll();
  String _lastBackdrop='';bool _personFocused=false;bool _initialFocus=true;Timer? _dwell;
  @override void initState(){super.initState();if(widget.people.isNotEmpty)_person=widget.initialPerson.clamp(0,widget.people.length-1);WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&widget.people.isNotEmpty){_scroll.align(_person*116.0,reducedMotion:true);_load();}});}
  @override void dispose(){++_generation;_dwell?.cancel();_peopleFocus.dispose();_filmsFocus.dispose();_scroll.dispose();super.dispose();}
  void _select(int next){
    setState((){_person=next.clamp(0,widget.people.length-1);_movie=0;_credits=[];_error=null;});
    _scroll.align(_person*116.0,reducedMotion:MediaQuery.disableAnimationsOf(context));
    ++_generation;_dwell?.cancel();_dwell=Timer(const Duration(milliseconds:180),()=>_load());
  }
  Future<void> _load({bool more=false})async{
    if(widget.people.isEmpty||more&&(_loading||!_more))return;
    final generation=++_generation,person=widget.people[_person].id ?? 0;
    final account=Constant.userID,kids=Constant.userIsKid,page=more?_page+1:1;
    setState(()=>_loading=true);
    try{
      final result=await (widget.loader?.call(person,page) ?? ApiService().videoByCast(person,page));
      if(!mounted||generation!=_generation||account!=Constant.userID||kids!=Constant.userIsKid)return;
      setState((){_loading=false;
        if(result.status!=200){_error='Filmography is unavailable.';return;}
        _error=null;_page=page;_more=result.morePage==true;
        final values=[if(more)..._credits,...result.result ?? <credits.Result>[]];
        final seen=<String>{};_credits=values.where((e)=>seen.add('${e.videoType}:${e.id}')).toList();
      });
      if(!more&&_initialFocus){_initialFocus=false;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&ModalRoute.of(context)?.isCurrent!=false)_filmsFocus.requestFocus();});}
    }catch(_){if(mounted&&generation==_generation)setState((){_loading=false;_error='Filmography is unavailable.';});}
  }
  Future<void> _open(credits.Result item)async{
    if(_opening)return;_opening=true;final focus=FocusManager.instance.primaryFocus;
    try{await Utils.openDetails(context:context,controller:widget.controller,videoId:item.id ?? 0,
      videoType:item.videoType ?? 0,subVideoType:item.subVideoType ?? 0,typeId:item.typeId ?? 0,
      title:item.name,thumbnail:item.thumbnail,landscape:item.landscape);}
    finally{_opening=false;if(mounted&&focus?.context!=null)focus!.requestFocus();}
  }
  @override Widget build(BuildContext context){
    if(widget.people.isEmpty)return const Center(child:Text('Cast information is unavailable.',style:TextStyle(color:Colors.white60)));
    final person=widget.people[_person],movie=_credits.isEmpty?null:_credits[_movie.clamp(0,_credits.length-1)];
    final backdrop=movie==null?'':tvFirstArtwork([movie.landscape,movie.thumbnail]);
    if(backdrop!=_lastBackdrop){_lastBackdrop=backdrop;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)widget.onBackdropChanged?.call(backdrop);});}
    return Stack(fit:StackFit.expand,children:[
      if(!widget.externalBackdrop&&movie!=null)MyNetworkImage(imageUrl:tvFirstArtwork([movie.landscape,movie.thumbnail]),fit:BoxFit.cover,imgWidth:1280,imgHeight:720),
      if(!widget.externalBackdrop)const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0xfc080f18),Color(0xd0080f18),Color(0x58080f18)]))),
      TvConfiguredSections(page:'cast',sections:{
        'person':Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[

            if(person.personalInfo?.isNotEmpty==true)Text(person.personalInfo!,maxLines:2,overflow:TextOverflow.ellipsis,style:GoogleFonts.inter(color:Colors.white70,fontSize:13,height:1.4)),
          ])),
        ]),
        const SizedBox(height:12),SizedBox(height:MediaQuery.textScalerOf(context).scale(124).clamp(124.0,160.0),child:Focus(focusNode:_peopleFocus,onFocusChange:(v)=>setState(()=>_personFocused=v),onKeyEvent:(_,e){
          if(e is! KeyDownEvent&&e is! KeyRepeatEvent)return KeyEventResult.ignored;
          if(e.logicalKey==LogicalKeyboardKey.arrowLeft||e.logicalKey==LogicalKeyboardKey.arrowRight){_select(_person+(e.logicalKey==LogicalKeyboardKey.arrowLeft?-1:1));return KeyEventResult.handled;}
          if(e.logicalKey==LogicalKeyboardKey.arrowDown){_filmsFocus.requestFocus();return KeyEventResult.handled;}
          if(e.logicalKey==LogicalKeyboardKey.arrowUp){widget.onExitUp?.call();return KeyEventResult.handled;}
          return KeyEventResult.ignored;
        },child:Stack(children:[Positioned.fill(child:ExcludeFocus(child:ListView.builder(controller:_scroll,physics:const NeverScrollableScrollPhysics(),scrollDirection:Axis.horizontal,itemExtent:116,padding:EdgeInsets.only(right:MediaQuery.sizeOf(context).width),
          itemCount:widget.people.length,itemBuilder:(context,i)=>GestureDetector(onTap:()=>_select(i),child:Semantics(label:widget.people[i].name,button:true,excludeSemantics:true,child:Column(children:[
            Container(padding:const EdgeInsets.all(3),decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:Colors.transparent,width:2)),
              child:TvCastPortrait(url:widget.people[i].image,size:76)),
            const SizedBox(height:4),Padding(padding:const EdgeInsets.symmetric(horizontal:5),child:Text(widget.people[i].name ?? '',textAlign:TextAlign.center,maxLines:2,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:12))),
          ])))))),if(_personFocused)const Positioned(left:15,top:0,width:86,height:86,child:IgnorePointer(child:DecoratedBox(
            decoration:BoxDecoration(shape:BoxShape.circle,border:Border.fromBorderSide(BorderSide(color:Colors.white,width:2))))))]))),
        ]),
        'filmography':Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const SizedBox(height:8),Text('Filmography',style:GoogleFonts.inter(color:Colors.white,fontSize:14,fontWeight:FontWeight.w600)),const SizedBox(height:8),

        if(_error!=null)Text(_error!,style:GoogleFonts.inter(color:Colors.white54,fontSize:13)),
        if(_loading)const LinearProgressIndicator(),
        Expanded(child:TvCatalogueGrid(tagScreen:'cast_filmography',showHero:true,heroOnFocusOnly:true,externalBackdrop:widget.externalBackdrop,focusNode:_filmsFocus,onExitUp:()=>_peopleFocus.requestFocus(),onIndexChanged:(i)=>setState(()=>_movie=i),onEnd:()=>_load(more:true),items:[
          for(final item in _credits)TvGridItem(id:'${item.videoType}:${item.id}',title:item.name ?? '',vjName:item.tvMetadata.vjName,titleLogo:item.tvMetadata.titleLogo,metadata:item.tvMetadata,description:item.description ?? '',image:tvFirstArtwork([item.landscape,item.thumbnail]),onPressed:()=>_open(item)),
        ])),
      ])),
      }),
    ]);
  }
}
