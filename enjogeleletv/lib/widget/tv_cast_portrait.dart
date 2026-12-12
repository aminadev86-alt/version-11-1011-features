import 'package:flutter/material.dart';
import 'package:enjogerere/utils/tv_images.dart';

class TvCastPortrait extends StatelessWidget {
  final String? url;
  final double size;
  const TvCastPortrait({super.key,this.url,this.size=64});
  @override Widget build(BuildContext context){
    final source=url?.trim() ?? '';
    Widget missing()=>SizedBox(width:size,height:size,child:const ColoredBox(color:Color(0xff182737),child:Center(child:Icon(Icons.person,color:Colors.white54,size:36))));
    return ClipOval(child:source.isEmpty?missing():Image(
      image:tvImageProvider(source,width:size,height:size,dpr:MediaQuery.devicePixelRatioOf(context)),
      width:size,height:size,fit:BoxFit.cover,errorBuilder:(_,__,___)=>missing()));
  }
}
