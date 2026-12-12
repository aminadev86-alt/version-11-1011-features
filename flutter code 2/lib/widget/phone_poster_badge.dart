import '../model/poster_presentation.dart';
import '../model/content_title_identity.dart';
import 'package:flutter/material.dart';

import '../model/phone_poster_decoration.dart';
import '../utils/constant.dart';

String? phonePosterMediaType(int? videoType, int? subVideoType) {
  final type = subVideoType == Constant.movieContentType ||
          subVideoType == Constant.showContentType
      ? subVideoType
      : videoType;
  if (type == Constant.movieContentType) return 'Movie';
  if (type == Constant.showContentType) return 'Series';
  return null;
}

/// Paint the label and corner selected by the catalogue's admin rules.
class PhonePosterBadge extends StatelessWidget {
  const PhonePosterBadge({super.key, this.editorial});

  final PhonePosterTag? editorial;

  @override
  Widget build(BuildContext context) {
    final tag = editorial;
    if (!PosterPresentation.badgesEnabled || tag == null ||
        (tag.expiresAt != null && !tag.expiresAt!.isAfter(DateTime.now()))) {
      return const SizedBox.shrink();
    }
    final alignment = switch (tag.corner) {
      PosterBadgeCorner.topLeft => Alignment.topLeft,
      PosterBadgeCorner.topRight => Alignment.topRight,
      PosterBadgeCorner.bottomLeft => Alignment.bottomLeft,
      PosterBadgeCorner.bottomRight => Alignment.bottomRight,
    };
    return IgnorePointer(
      child: Align(
        alignment: alignment,
        child: Container(
          margin: const EdgeInsets.all(7),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            tag.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFF0B1118),
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
          ),
        ),
      ),
    );
  }
}

/// Structural part marker, independent of promotional badge settings.
class PhonePartMarker extends StatelessWidget {
  final String? title;
  final PhonePosterTag? editorial;
  final Object? explicitPart;
  const PhonePartMarker({super.key,this.title,this.editorial,this.explicitPart});
  @override Widget build(BuildContext context) {
    final part=ContentTitleIdentity.parse(title ?? '',explicitPart:explicitPart).part;
    if(part==null)return const SizedBox.shrink();
    return IgnorePointer(child:Align(alignment:editorial?.corner==PosterBadgeCorner.topRight?Alignment.topLeft:Alignment.topRight,child:Container(
      margin:const EdgeInsets.all(7),padding:const EdgeInsets.symmetric(horizontal:7,vertical:3),
      decoration:BoxDecoration(color:const Color(0xee0b1722),borderRadius:BorderRadius.circular(5),border:Border.all(color:const Color(0xff00b4d8))),
      child:Semantics(label:'Part $part',child:Text(part,style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w700))),
    )));
  }
}
