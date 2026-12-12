import '../model/poster_presentation.dart';
import '../model/phone_poster_decoration.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/services/tv_tag_rules.dart';

/// Positioned inside a card's Stack, so its bounds stay inside the artwork.
class TvCardTag extends StatelessWidget {
  final TvTileMetadata metadata;
  final bool focused;
  final String screen;
  final String? section,content;
  final double reservedBottom;
  const TvCardTag({super.key,required this.metadata,required this.focused,required this.screen,this.section,this.content,this.reservedBottom=0});
  @override Widget build(BuildContext context){
    if (!PosterPresentation.badgesEnabled) return const SizedBox.shrink();
    final editorial = metadata.editorial;
    if (editorial != null) {
      final right = editorial.corner == PosterBadgeCorner.topRight ||
          editorial.corner == PosterBadgeCorner.bottomRight;
      final bottom = editorial.corner == PosterBadgeCorner.bottomLeft ||
          editorial.corner == PosterBadgeCorner.bottomRight;
      return Positioned(
        left: right ? null : 8, right: right ? 8 : null,
        top: bottom ? null : 8,
        bottom: bottom ? (reservedBottom > 8 ? reservedBottom : 8) : null,
        child: IgnorePointer(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6)),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
              child: Text(editorial.label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF0B1118), fontSize: 12,
                    fontWeight: FontWeight.w700))),
          ),
        )),
      );
    }
    if(!focused)return const SizedBox.shrink();
    final rule=TvTagRule.resolve({...?TvPresentationScope.of(context)?.data['tag_rules'] as Map<String,dynamic>?,...TvPresentationScope.tagsOf(context)},screen:screen,section:section,content:content);
    if(!rule.enabled)return const SizedBox.shrink();
    final label=switch(rule.source){'custom'=>rule.label.trim(),'rating'=>metadata.rating==null?'':'★ ${metadata.rating!.toStringAsFixed(1)}','quality'=>metadata.quality ?? '', 'language'=>metadata.languageName ?? '',_=>''};
    if(label.isEmpty)return const SizedBox.shrink();
    final right=rule.anchor.endsWith('Right'),bottom=rule.anchor.startsWith('bottom');
    return Positioned(left:right?null:rule.insetX,right:right?rule.insetX:null,top:bottom?null:rule.insetY,bottom:bottom?(rule.insetY<reservedBottom?reservedBottom:rule.insetY):null,child:IgnorePointer(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:130),child:DecoratedBox(decoration:BoxDecoration(color:const Color(0xee101b27),borderRadius:BorderRadius.circular(6),border:Border.all(color:const Color(0x886d8295))),child:Padding(padding:const EdgeInsets.symmetric(horizontal:7,vertical:4),child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:rule.source=='rating'?const Color(0xffffd166):Colors.white,fontSize:rule.fontSize,fontWeight:FontWeight.w700)))))));
  }
}

/// Part identity is not an optional promotional badge.
class TvPartMarker extends StatelessWidget {
  final TvTileMetadata metadata;
  const TvPartMarker({super.key,required this.metadata});
  @override Widget build(BuildContext context) {
    final part=metadata.part;
    if(part==null)return const SizedBox.shrink();
    final right=metadata.editorial?.corner!=PosterBadgeCorner.topRight;
    return Positioned(top:8,right:right?8:null,left:right?null:8,child:IgnorePointer(child:Semantics(label:'Part $part',child:DecoratedBox(
      decoration:BoxDecoration(color:const Color(0xee0b1722),borderRadius:BorderRadius.circular(5),border:Border.all(color:const Color(0xff00b4d8))),
      child:Padding(padding:const EdgeInsets.symmetric(horizontal:7,vertical:3),child:Text(part,style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700)))))));
  }
}
