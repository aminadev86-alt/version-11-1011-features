import 'package:flutter/material.dart';

/// Content translation only. Focus ownership never follows a scroll position.
/// All TV rails use the same offset, reduced-motion and drag settlement rules.
class TvAnchorScroll extends ScrollController {
  bool dragging=false;bool _disposed=false;
  @override void dispose(){_disposed=true;super.dispose();}
  void align(double offset,{required bool reducedMotion}) {
    if(_disposed||!offset.isFinite||!hasClients||positions.length!=1||dragging||!position.hasContentDimensions)return;
    final target=offset.clamp(0.0,position.maxScrollExtent);
    if((target-position.pixels).abs()<.5)return;
    if(reducedMotion){jumpTo(target);}else{animateTo(target,duration:const Duration(milliseconds:160),curve:Curves.easeOutCubic);}
  }
  void drag(double delta){
    if(_disposed||!delta.isFinite||!hasClients||positions.length!=1||!position.hasContentDimensions)return;dragging=true;
    jumpTo((offset-delta).clamp(0.0,position.maxScrollExtent));
  }
  int settle(double extent,int count){
    dragging=false;
    if(_disposed||!hasClients||positions.length!=1||count<=0||!extent.isFinite||extent<=0||!position.hasContentDimensions)return 0;
    return (offset/extent).round().clamp(0,count-1);
  }
}
