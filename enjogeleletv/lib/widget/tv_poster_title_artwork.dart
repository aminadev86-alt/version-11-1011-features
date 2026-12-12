import 'package:flutter/material.dart';
import 'package:enjogerere/utils/tv_images.dart';

/// Authentic uploaded/TMDB title images are part of the poster composition.
/// Independent of the ordinary text-overlay setting; never synthesize lettering.
class TvPosterTitleArtwork extends StatelessWidget {
  final String? url, fallback;
  const TvPosterTitleArtwork({super.key, this.url, this.fallback});
  @override
  Widget build(BuildContext context) {
    bool valid(String? value) {
      final uri=Uri.tryParse(value?.trim() ?? '');
      return uri!=null && uri.scheme=='https' && uri.host.isNotEmpty && uri.userInfo.isEmpty &&
          !uri.path.contains('/title-artwork/') && !uri.path.contains('/tv-poster/');
    }
    final primary=valid(url)?url!.trim():valid(fallback)?fallback!.trim():null;
    if(primary==null)return const SizedBox.shrink();
    return LayoutBuilder(builder:(context,bounds){
      if(!bounds.maxWidth.isFinite || !bounds.maxHeight.isFinite)return const SizedBox.shrink();
      final width=bounds.maxWidth*.88, height=bounds.maxHeight*.33;
      Widget logo(String source,{bool retry=true})=>Image(
        image:tvImageProvider(source,width:width,height:height,dpr:MediaQuery.devicePixelRatioOf(context)),
        key:ValueKey('tv-poster-logo:$source'),
        width:width,height:height,fit:BoxFit.contain,excludeFromSemantics:true,
        errorBuilder:(_,__,___)=>retry&&valid(fallback)&&fallback!.trim()!=source?logo(fallback!.trim(),retry:false):const SizedBox.shrink());
      // A single cheap GPU gradient keeps authentic white/light logos readable
      // against pale scenes. Never rasterize, blur, recolor, or draw text.
      return IgnorePointer(child:Stack(fit:StackFit.expand,children:[
        const Positioned.fill(child:DecoratedBox(decoration:BoxDecoration(
          gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
            colors:[Colors.transparent,Color(0x5006101c),Color(0xd908111d)],
            stops:[0.36,0.65,1])))),
        Align(alignment:const Alignment(0,.83),child:logo(primary)),
      ]));
    });
  }
}
