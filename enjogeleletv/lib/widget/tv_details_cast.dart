import 'package:flutter/material.dart';
import 'package:enjogerere/model/contentdetailmodel.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:enjogerere/widget/tv_cast_portrait.dart';

/// The details rail and filmography use the same photographic presentation.
class TvDetailsCast extends StatelessWidget {
  final List<Cast> people;
  final ValueChanged<int> onSelect;
  const TvDetailsCast({super.key,required this.people,required this.onSelect});
  @override Widget build(BuildContext context) {
    if(people.isEmpty)return const SizedBox.shrink();
    return SizedBox(height:112,child:SingleChildScrollView(
      scrollDirection:Axis.horizontal,child:Row(children:[
      for(final entry in people.take(8).indexed) Padding(padding:const EdgeInsets.only(right:12),child:SizedBox(width:104,child:TvFocusTile(
          label:entry.$2.name ?? 'Cast',revealOnFocus:true,onPressed:()=>onSelect(entry.$1),
          builder:(context,focused)=>Column(mainAxisAlignment:MainAxisAlignment.center,children:[
            TvCastPortrait(url:entry.$2.image,size:72),
            const SizedBox(height:6),
            Text(entry.$2.name ?? '',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(color:Colors.white,fontSize:12)),
          ])))),
      ])));
  }
}
