import 'package:enjogerere/utils/tv_images.dart';
import 'package:enjogerere/model/content_title_identity.dart';
import 'package:flutter/material.dart';

/// Prefer uploaded title artwork; show text only when artwork is unavailable.
class TvTitleArtwork extends StatelessWidget {
  final String title;
  final String? logoUrl,fallbackUrl;
  final Key? textKey;
  final bool showTextFallback;
  final ValueChanged<bool>? onArtworkFrame;
  const TvTitleArtwork({super.key,required this.title,this.logoUrl,this.fallbackUrl,this.textKey,this.showTextFallback=false,this.onArtworkFrame});
  @override Widget build(BuildContext context) {
    final viewport=MediaQuery.sizeOf(context);
    final displayTitle=ContentTitleIdentity.parse(title).title;
    bool valid(Uri? u)=>u!=null&&u.scheme=='https'&&u.host.isNotEmpty&&u.userInfo.isEmpty;
    final primary=Uri.tryParse(logoUrl?.trim() ?? ''),alternate=Uri.tryParse(fallbackUrl?.trim() ?? '');
    final uri=valid(primary)?primary:valid(alternate)?alternate:null;
    Widget fallback()=>showTextFallback && title.trim().isNotEmpty ? LayoutBuilder(builder:(context,bounds){
      final preferred=(viewport.height*.045).clamp(20.0,36.0).toDouble();
      final scale=MediaQuery.textScalerOf(context).scale(preferred)/preferred;
      final size=bounds.maxHeight.isFinite ? preferred.clamp(1.0,(bounds.maxHeight/(2.2*scale)).clamp(1.0,preferred)).toDouble() : preferred;
      return Text(displayTitle,key:textKey,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontFamily:'TvSans',fontSize:size,fontWeight:FontWeight.w700,color:Colors.white,height:1.1));
    }) : const SizedBox.shrink();
    return LayoutBuilder(builder:(context,bounds) {
      final available=bounds.maxWidth.isFinite?bounds.maxWidth:viewport.width*.62;
      if (uri == null) return fallback();
      final width=(viewport.width*.26).clamp(200.0,340.0).clamp(0.0,available);
      final height=(viewport.height*.11).clamp(56.0,88.0);
      Widget artwork(String source,{bool secondary=false})=>Image(width:width,height:height,key:ValueKey('$title|$source'),
          image:tvImageProvider(source,width:width,height:height,dpr:MediaQuery.devicePixelRatioOf(context)),
          fit:BoxFit.contain,alignment:Alignment.centerLeft,gaplessPlayback:false,
          frameBuilder: (context, child, frame, synchronous) {
            if (!synchronous && frame == null) {
              return SizedBox(width: width, height: height);
            }
            onArtworkFrame?.call(true);
            return child;
          },
          errorBuilder: (context, error, stack) {
            final alternate = Uri.tryParse(fallbackUrl ?? '');
            if (!secondary && valid(alternate) && alternate.toString() != source) {
              return artwork(alternate.toString(), secondary: true);
            }
            onArtworkFrame?.call(false);
            return fallback();
          });
      return Align(alignment:Alignment.centerLeft,child:Semantics(label:displayTitle,header:true,child:ExcludeSemantics(child:artwork(uri.toString()))));
    });
  }
}
