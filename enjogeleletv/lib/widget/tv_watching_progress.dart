import 'package:flutter/material.dart';

/// Catalogue playback position and duration use milliseconds, like the player.
double tvWatchingProgress(int? position,int? duration){
  if(position==null||duration==null||position<0||duration<=0)return 0;
  return (position/duration).clamp(0.0,1.0);
}
class TvWatchingProgress extends StatelessWidget{
  final int? position,duration;
  const TvWatchingProgress({super.key,this.position,this.duration});
  @override Widget build(BuildContext context)=>Semantics(label:'Viewing progress',value:'${(tvWatchingProgress(position,duration)*100).round()} percent',child:LinearProgressIndicator(value:tvWatchingProgress(position,duration),minHeight:3,color:const Color(0xffb6e7ff),backgroundColor:Colors.white24));
}
