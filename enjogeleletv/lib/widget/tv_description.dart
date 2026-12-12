import 'package:enjogerere/utils/tv_readable_type.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
class TvDescription extends StatefulWidget {
  final String text;
  const TvDescription({super.key,required this.text});
  @override State<TvDescription> createState()=>_TvDescriptionState();
}
class _TvDescriptionState extends State<TvDescription>{
  bool _expanded=false;
  @override void didUpdateWidget(covariant TvDescription old){super.didUpdateWidget(old);if(old.text!=widget.text)_expanded=false;}
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,bounds){
    final style=tvReadableType(context,'details.synopsis',size:tvUiDimension(context,'body_size',14));
    TextPainter measure(String text)=>TextPainter(text:TextSpan(text:text,style:style),maxLines:3,
      textScaler:MediaQuery.textScalerOf(context),textDirection:Directionality.of(context))..layout(maxWidth:bounds.maxWidth);
    final full=measure(widget.text);final overflow=full.didExceedMaxLines;full.dispose();
    if(!overflow&&!_expanded)return Text(widget.text,key:const ValueKey('tv-description'),style:style);
    var prefix=widget.text;
    if(!_expanded){
      final chars=widget.text.characters;var lo=0,hi=chars.length;
      while(lo<hi){final mid=(lo+hi+1)~/2;final p=measure('${chars.take(mid)}…');final lines=p.computeLineMetrics();
        final fits=!p.didExceedMaxLines&&lines.isNotEmpty&&lines.last.width<=bounds.maxWidth-44;p.dispose();
        if(fits)lo=mid;else hi=mid-1;
      }
      prefix='${chars.take(lo).toString().trimRight()}…';
    }
    return Text.rich(TextSpan(children:[TextSpan(text:prefix),WidgetSpan(alignment:PlaceholderAlignment.middle,
      child:TvFocusTile(label:_expanded?'Collapse description':'Expand description',onPressed:()=>setState(()=>_expanded=!_expanded),
        builder:(context,focused)=>SizedBox(width:40,height:28,child:Icon(_expanded?Icons.expand_less:Icons.expand_more,
          size:20,color:focused?Colors.white:Colors.white60))))]),
      key:const ValueKey('tv-description'),style:style,softWrap:true);
  });
}
