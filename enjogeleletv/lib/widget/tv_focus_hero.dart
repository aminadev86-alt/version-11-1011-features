import 'package:enjogerere/utils/tv_readable_type.dart';
import 'package:enjogerere/model/tv_tile_metadata.dart';
import 'package:enjogerere/widget/tv_content_badges.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TvFocusHero extends StatelessWidget {
  final String title,description,image,thumbnail,metadata;
  final String? titleLogo;
  final double? infoHeight;
  final String descriptionBinding;
  final TvTileMetadata tags;
  final bool portrait,fullscreen,paintBackground,showTextFallback;
  const TvFocusHero({super.key,required this.title,this.description='',this.image='',
    this.thumbnail='',this.metadata='',this.titleLogo,this.infoHeight,this.tags=const TvTileMetadata(),this.descriptionBinding='content.description',this.portrait=false,this.fullscreen=false,this.paintBackground=true,this.showTextFallback=false});
  @override Widget build(BuildContext context) {

    return LayoutBuilder(builder:(context,bounds)=>Stack(fit:StackFit.expand,children:[
      if(paintBackground)ColoredBox(color:tvUiColor(context,'background',const Color(0xff101b27))),
      if(paintBackground&&!portrait&&image.isNotEmpty)Positioned.fill(child:MyNetworkImage(
        imageUrl:image,fallbackUrl:thumbnail,fit:BoxFit.cover,imgWidth:1280,imgHeight:720)),
      if(paintBackground)const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(
        colors:[Color(0xff080f18),Color(0xf0080f18),Color(0x38080f18)],stops:[0,.5,1]))),
      if(paintBackground)const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
        colors:[Colors.transparent,Color(0xff080f18)]))),
      if(portrait&&image.isNotEmpty)Positioned(right:24,top:fullscreen?bounds.maxHeight*.08:12,bottom:fullscreen?bounds.maxHeight*.43:12,
        width:(bounds.maxHeight-24).clamp(60.0,fullscreen?280.0:180.0),child:ClipOval(child:MyNetworkImage(
          imageUrl:image,fit:BoxFit.cover,imgWidth:180,imgHeight:180,shape:BoxShape.circle))),
      if(infoHeight==null||infoHeight!>=100)Align(alignment:fullscreen?Alignment.topLeft:Alignment.centerLeft,child:SizedBox(width:bounds.maxWidth*(fullscreen ? 0.56 : 0.66),
        height:fullscreen?(infoHeight ?? bounds.maxHeight*(TvPresentationScope.of(context)?.number('hero_fraction',.58) ?? .40)):null,
        child:Padding(padding:EdgeInsets.only(top:fullscreen?(infoHeight==null?bounds.maxHeight*.08:8):8,bottom:8),child:Column(mainAxisSize:MainAxisSize.min,
          crossAxisAlignment:CrossAxisAlignment.start,children:[
            Flexible(child:TvTitleArtwork(title:title,showTextFallback:showTextFallback && !portrait,logoUrl:titleLogo,fallbackUrl:tags.titleLogoFallback,textKey:const ValueKey('tv-focus-hero-title'))),
            const SizedBox(height:8),TvContentBadges(metadata:tags),
            if(description.isNotEmpty&&(infoHeight==null||infoHeight!>=140||(descriptionBinding.startsWith('episodes.')&&infoHeight!>=104)))...[const SizedBox(height:6),Text(description,maxLines:2,
              overflow:TextOverflow.ellipsis,style:tvReadableType(context,descriptionBinding,size:13))],
          ])))),
    ]));
  }
}

class TvArtworkBackdrop extends StatelessWidget {
  final String image,fallback;
  const TvArtworkBackdrop({super.key,this.image='',this.fallback=''});
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    ColoredBox(color:tvUiColor(context,'background',const Color(0xff080f18))),
    if(image.isNotEmpty)MyNetworkImage(key:const ValueKey('tv-page-backdrop'),imageUrl:image,fallbackUrl:fallback,fit:BoxFit.cover,
      imgWidth:MediaQuery.sizeOf(context).width,imgHeight:MediaQuery.sizeOf(context).height),
    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0xf5080f18),Color(0xc4080f18),Color(0x40080f18)],stops:[0,.36,1]))),
    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
      colors:[Color(0x50080f18),Color(0x10080f18),Color(0xf0080f18)],stops:[0,.45,1]))),
  ]);
}
