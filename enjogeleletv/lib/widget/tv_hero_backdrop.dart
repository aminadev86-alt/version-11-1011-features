import 'package:enjogerere/widget/tv_preview.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/widget/mynetworkimg.dart';
import 'package:enjogerere/utils/color.dart';

/// Dark reading area on the left, undimmed cover/face artwork on the right.
class TvHeroBackdrop extends StatelessWidget {
 final String image;final String? fallback;
 final String trailer,trailerType;final bool previewEnabled;
 const TvHeroBackdrop({super.key,required this.image,this.fallback,this.trailer='',this.trailerType='',this.previewEnabled=false});
 @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,bounds)=>Stack(fit:StackFit.expand,children:[
  ColoredBox(color:appBgColor),
  if(image.isNotEmpty||fallback?.isNotEmpty==true)...[
   Opacity(opacity:.24,child:MyNetworkImage(imageUrl:image,fallbackUrl:fallback,fit:BoxFit.cover,imgWidth:bounds.maxWidth,imgHeight:bounds.maxHeight)),
   Positioned(left:bounds.maxWidth*.34,right:0,top:0,height:bounds.maxHeight,child:ShaderMask(blendMode:BlendMode.dstIn,shaderCallback:(rect)=>const LinearGradient(colors:[Colors.transparent,Colors.white,Colors.white],stops:[0,.22,1]).createShader(rect),child:Stack(fit:StackFit.expand,children:[MyNetworkImage(key:const ValueKey('tv-hero-clear-cover'),imageUrl:image,fallbackUrl:fallback,fit:BoxFit.cover,imgWidth:bounds.maxWidth,imgHeight:bounds.maxHeight),if(previewEnabled&&trailer.isNotEmpty)TvPreview(url:trailer,type:trailerType,enabled:true)]))),
  ],
  const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[appBgColor,Color(0xf6080f18),Color(0x9b080f18),Color(0x00080f18)],stops:[0,.29,.52,.77]))),
  const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,colors:[Color(0x00080f18),Color(0x99080f18),appBgColor],stops:[0,.53,1]))),
 ]));
}
