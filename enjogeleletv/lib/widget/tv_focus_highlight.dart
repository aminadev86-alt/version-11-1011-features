import 'package:flutter/material.dart';

/// Paints inside the target: clipping ancestors cannot remove the focus cue.
/// A dark isolation stroke plus cyan/white works over light or dark artwork.
class TvFocusHighlight extends StatelessWidget {
  final bool focused, circular;
  final Widget child;
  final double radius;
  final Color colour;
  const TvFocusHighlight({super.key,required this.focused,required this.child,
    this.circular=false,this.radius=12,this.colour=const Color(0xff00e5ff)});
  @override Widget build(BuildContext context)=>CustomPaint(
    foregroundPainter:_FocusRing(focused,circular,radius,colour),child:child);
}
class _FocusRing extends CustomPainter {
  final bool focused,circular;final double radius;final Color colour;
  const _FocusRing(this.focused,this.circular,this.radius,this.colour);
  @override void paint(Canvas canvas,Size size){
    if(!focused||size.shortestSide<4)return;
    final inset=(size.shortestSide/4).clamp(0.0,2.0).toDouble();
    final rect=(Offset.zero&size).deflate(inset);
    final rrect=RRect.fromRectAndRadius(rect,Radius.circular(radius.clamp(0.0,size.shortestSide/2).toDouble()));
    void stroke(Color colour,double width){
      final paint=Paint()..color=colour..style=PaintingStyle.stroke..strokeWidth=width.clamp(0.0,inset*2).toDouble()..isAntiAlias=true;
      if(circular)canvas.drawOval(rect,paint);else canvas.drawRRect(rrect,paint);
    }
    stroke(const Color(0xff020811),3);stroke(colour,2);
  }
  @override bool shouldRepaint(covariant _FocusRing old)=>focused!=old.focused||circular!=old.circular||radius!=old.radius||colour!=old.colour;
}

/// Strong default for native buttons in alerts/recovery screens too.
ButtonStyle tvRemoteButtonStyle()=>ButtonStyle(
  shape:const WidgetStatePropertyAll(RoundedRectangleBorder()),
  side:WidgetStateProperty.resolveWith((states)=>states.contains(WidgetState.focused)
    ?const BorderSide(color:Color(0xff00e5ff),width:2):const BorderSide(color:Colors.transparent,width:2)),
  backgroundColor:WidgetStateProperty.resolveWith((states)=>states.contains(WidgetState.focused)?const Color(0xff002b36):null),
  foregroundColor:WidgetStateProperty.resolveWith((states)=>states.contains(WidgetState.focused)?Colors.white:null),
);
