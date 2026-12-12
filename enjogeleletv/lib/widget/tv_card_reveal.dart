import 'package:enjogerere/services/tv_presentation.dart';
import 'package:flutter/material.dart';

/// Holds layout and input targets steady while visual content becomes ready.
/// Errors and missing artwork settle too: a card must never remain hidden.
class TvCardReveal extends StatefulWidget {
  final String artwork;
  final Widget child;
  const TvCardReveal({super.key,required this.artwork,required this.child});
  @override State<TvCardReveal> createState()=>TvCardRevealState();
}
class TvCardRevealState extends State<TvCardReveal> {
  bool _settled=false;
  @override void didUpdateWidget(covariant TvCardReveal old){super.didUpdateWidget(old);if(old.artwork!=widget.artwork)_settled=false;}
  void settle(){if(_settled)return;final artwork=widget.artwork;WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&!_settled&&widget.artwork==artwork)setState(()=>_settled=true);});WidgetsBinding.instance.ensureVisualUpdate();}
  @override Widget build(BuildContext context){
    final together=TvPresentationScope.of(context)?.artworkLoading!='card_first';
    final visible=!together||_settled||widget.artwork.trim().isEmpty;
    return Stack(fit:StackFit.passthrough,children:[
      // Opacity retains semantics, hit testing and the existing remote owner.
      AnimatedOpacity(opacity:visible?1:0,duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:120),child:widget.child),
      if(!visible)const Positioned.fill(child:IgnorePointer(child:DecoratedBox(key:ValueKey('tv-card-loading'),decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0xff142130),Color(0xff0d1722)]))))),
    ]);
  }
}
