import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_focus_tile.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Icon-led actions and underlined tabs. No persistent rectangular button face.
class TvActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final FocusNode? focusNode;
  final ValueChanged<bool>? onFocusChange;
  final bool autofocus,primary,selected,compact,revealOnFocus,iconOnly;
  const TvActionButton({super.key,required this.label,required this.onPressed,this.icon,this.focusNode,
    this.onFocusChange,this.autofocus=false,this.primary=false,this.selected=false,
    this.compact=false,this.revealOnFocus=true,this.iconOnly=false});
  @override Widget build(BuildContext context) {
    final presentation=TvPresentationScope.of(context);
    final displayLabel=presentation?.label('action.${label.toLowerCase().replaceAll(' ', '_')}',label) ?? label;
    if(!(presentation?.visible('action.${label.toLowerCase().replaceAll(' ', '_')}') ?? true))return const SizedBox.shrink();
    final back=label=='Back';
    return TvFocusTile(label:displayLabel,focusNode:focusNode,autofocus:autofocus,onPressed:onPressed,
      onFocusChange:onFocusChange,revealOnFocus:revealOnFocus,builder:(context,focused)=> iconOnly&&icon!=null ? SizedBox(width:60,height:62,child:Column(children:[
        Icon(icon,size:24,color:onPressed==null?Colors.white38:focused?const Color(0xffb6e7ff):Colors.white),
        const SizedBox(height:6),
        if(focused&&!label.startsWith('Read '))Expanded(child:FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.topCenter,child:SizedBox(width:60,child:Text(displayLabel,textAlign:TextAlign.center,softWrap:true,maxLines:2,style:GoogleFonts.inter(color:Colors.white,fontSize:11,height:1.15))))),
      ])) : Opacity(opacity:onPressed==null ? 0.4 : 1.0,
        child:AnimatedContainer(duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:100),
          constraints:const BoxConstraints(minHeight:44,minWidth:40),
          padding:EdgeInsets.symmetric(horizontal:back?8:8,vertical:6),
          decoration:BoxDecoration(border:Border(bottom:BorderSide(width:2,
            color:selected?const Color(0xff45d4f4):Colors.transparent))),
          child:back?const Icon(Icons.arrow_back_rounded,color:Colors.white,size:24):Row(
            mainAxisSize:MainAxisSize.min,children:[
              if(icon!=null)...[
                if(primary)Container(width:30,height:30,decoration:const BoxDecoration(color:Color(0xfff1f3f5),shape:BoxShape.circle),
                  child:Icon(icon,size:20,color:const Color(0xff101820)))
                else Icon(icon,size:20,color:focused?Colors.white:const Color(0xffc2cbd4)),
                const SizedBox(width:9),
              ],
              Flexible(child:Text(displayLabel,softWrap:true,maxLines:3,
                style:tvUiTextStyle(context,'action.${label.toLowerCase().replaceAll(' ', '_')}',GoogleFonts.inter(color:focused||primary||selected?Colors.white:const Color(0xffc2cbd4),
                  fontSize:primary?16:14,height:1.2,fontWeight:primary||focused?FontWeight.w600:FontWeight.w500)))),
            ]))));
  }
}
