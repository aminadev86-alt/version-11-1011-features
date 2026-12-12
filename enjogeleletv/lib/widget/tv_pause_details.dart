import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:enjogerere/model/content_title_identity.dart';
import 'package:enjogerere/model/poster_presentation.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Decorative paused information; the video remains the primary artwork.
class TvPauseDetails extends StatelessWidget {
  final String title,description,metadata,poster;final String? logo,contentPart;
  const TvPauseDetails({super.key,required this.title,this.description='',this.metadata='',this.poster='',this.logo,this.contentPart});
  @override Widget build(BuildContext context) {
    final identity=ContentTitleIdentity.parse(title,explicitPart:contentPart);
    final displayTitle=identity.title;
    final details=[if(metadata.trim().isNotEmpty)metadata,if(identity.part!=null)'Part ${identity.part}',if(identity.vj!=null&&PosterPresentation.vjEnabled('player',platform:'tv'))'VJ ${identity.vj}'].join(' · ');
    return IgnorePointer(child:Semantics(label:'Paused: $displayTitle',child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(TvPresentationScope.of(context)?.label('player.paused','Paused') ?? 'Paused',style:GoogleFonts.inter(color:Colors.white70,fontSize:12)),
      const SizedBox(height:8),TvTitleArtwork(title:displayTitle,logoUrl:logo,showTextFallback:false),
      if(details.isNotEmpty)...[const SizedBox(height:6),Text(details,maxLines:1,overflow:TextOverflow.ellipsis,style:GoogleFonts.inter(color:Colors.white70,fontSize:13))],
      if(description.isNotEmpty)...[const SizedBox(height:8),Text(description,maxLines:2,overflow:TextOverflow.ellipsis,style:GoogleFonts.inter(color:Colors.white60,fontSize:12,height:1.35))],
    ])));
  }
}
