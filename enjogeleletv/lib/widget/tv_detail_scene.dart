import 'tv_hero_backdrop.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/widget/tv_title_artwork.dart';
import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_description.dart';
import 'package:flutter/material.dart';
class TvDetailScene extends StatelessWidget {
  final String title,description,artwork,metadata,trailer,trailerType;
  final String? fallbackArtwork;
  final List<Widget> actions,sections;
  final Widget? badges;
  final String? titleLogo,titleLogoFallback,vjName;
  final bool loading,previewEnabled,transitioning;
  final VoidCallback onBack;
  const TvDetailScene({super.key,required this.title,required this.description,required this.artwork,
    required this.metadata,required this.actions,required this.sections,required this.onBack,
    this.fallbackArtwork,this.titleLogo,this.titleLogoFallback,this.vjName,this.badges,this.trailer='',this.trailerType='',this.loading=false,this.previewEnabled=true,this.transitioning=false});
  @override Widget build(BuildContext context) {
    final size=MediaQuery.sizeOf(context);
    return Focus(canRequestFocus:false,child:Builder(builder:(focusContext)=>Stack(fit:StackFit.expand,children:[
      TvHeroBackdrop(image:artwork,fallback:fallbackArtwork,trailer:trailer,trailerType:trailerType,previewEnabled:previewEnabled&&!transitioning&&!loading),
      Padding(padding:EdgeInsets.symmetric(horizontal:tvUiDimension(context,'page_margin',size.width*.05).clamp(72.0,size.width*.20).toDouble(),vertical:tvUiDimension(context,'page_margin',size.height*.05)),
        child:FocusTraversalGroup(policy:ReadingOrderTraversalPolicy(),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          // TV remote Back handles navigation; do not reserve a visual back row.
          SizedBox(width:(size.width*.43).clamp(300.0,660.0),child:TvTitleArtwork(title:title.isEmpty?(loading?'Loading title…':'Title unavailable'):title,
                    showTextFallback:false,logoUrl:titleLogo,fallbackUrl:titleLogoFallback,textKey:const ValueKey('tv-detail-title'))),
          const SizedBox(height:8),
          Expanded(child:SingleChildScrollView(key:const PageStorageKey('tv-detail-scroll'),padding:const EdgeInsets.only(bottom:20),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              ConstrainedBox(constraints:BoxConstraints(minHeight:size.height*.32),child:Align(alignment:Alignment.topLeft,
                child:SizedBox(width:(size.width*.43).clamp(300.0,660.0),child:TvConfiguredSections(page:'details',sections:{
                  'title':const SizedBox.shrink(),
                  'badges':Padding(padding:const EdgeInsets.only(top:16),child:badges ?? const SizedBox.shrink()),
                  'metadata':badges==null&&vjName?.trim().isNotEmpty==true?Padding(padding:const EdgeInsets.only(top:8),child:Text(vjName!,style:const TextStyle(color:Colors.white70,fontSize:14))):const SizedBox.shrink(),
                  'synopsis':Padding(padding:const EdgeInsets.only(top:16,bottom:22),child:TvDescription(text:description)),
                  'actions':loading?const LinearProgressIndicator():Wrap(spacing:20,runSpacing:10,crossAxisAlignment:WrapCrossAlignment.center,children:actions),
                })))),
              const SizedBox(height:12),
              if((TvPresentationScope.of(context)?.order('details').contains('sections') ?? true)&&(TvPresentationScope.of(context)?.visible('details.sections') ?? true))
Column(key:const ValueKey('tv-detail-bottom-sections'),crossAxisAlignment:CrossAxisAlignment.start,children:sections),
            ]))),
        ]))),
      if(transitioning)const Positioned(right:28,bottom:24,child:IgnorePointer(child:SizedBox(width:22,height:22,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)))),
    ])));
  }
}
