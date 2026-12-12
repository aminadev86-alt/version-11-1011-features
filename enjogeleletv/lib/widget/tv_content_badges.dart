import '../model/poster_presentation.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
/// Only supplied/verified facts; no blanket HD or invented match score.
class TvContentBadges extends StatelessWidget {
  final TvTileMetadata metadata;final String? languageId;final bool showLanguage,compact;
  const TvContentBadges({super.key,required this.metadata,this.languageId,this.showLanguage=true,this.compact=false});
  @override Widget build(BuildContext context){
    final labels=<String>[
      if(!compact&&metadata.part!=null)'Part ${metadata.part}',
      if(PosterPresentation.vjEnabled('details', platform: 'tv')&&!compact&&metadata.vjName?.isNotEmpty==true)metadata.vjName!,
      if(!compact&&metadata.contentKind?.isNotEmpty==true)metadata.contentKind!,
      if(metadata.quality?.isNotEmpty==true)metadata.quality!,
      if(!compact&&metadata.year!=null)metadata.year!,
      if(!compact && metadata.ageRating!=null)'Age ${metadata.ageRating}',
      if(!compact && metadata.rating!=null)'★ ${metadata.rating!.toStringAsFixed(1)}',
      if(PosterPresentation.badgesEnabled && metadata.editorial != null) metadata.editorial!.label,
      if(showLanguage&&metadata.languageName!=null&&metadata.languageName!=metadata.vjName)metadata.languageName!,
      if(!compact&&metadata.matchPercent!=null)'${metadata.matchPercent}% match',
    ];
    return IgnorePointer(child:Wrap(spacing:6,runSpacing:4,children:[for(final label in labels.toSet().take(compact?1:12))
      DecoratedBox(decoration:BoxDecoration(color:const Color(0xdd101b27),borderRadius:BorderRadius.circular(6)),
        child:Padding(padding:EdgeInsets.symmetric(horizontal:compact?5:8,vertical:3),child:Text(label,maxLines:1,overflow:TextOverflow.ellipsis,
          style:tvUiTextStyle(context,'content.tags',TextStyle(fontFamily:'TvSans',height:1.16,color:label.startsWith('★')?const Color(0xffffd166):Colors.white,fontSize:compact?10:12,fontWeight:FontWeight.w600)))))]));
  }
}
class TvStatusBadge extends StatelessWidget{
 final String label;final bool accent;const TvStatusBadge({super.key,required this.label,this.accent=false});
 @override Widget build(BuildContext context)=>DecoratedBox(decoration:BoxDecoration(color:accent?const Color(0xffd6ecf8):const Color(0xff27323e),borderRadius:BorderRadius.circular(6)),child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),child:Text(label,style:TextStyle(fontFamily:'TvSans',height:1.16,color:accent?const Color(0xff112d41):Colors.white,fontSize:12))));
}
