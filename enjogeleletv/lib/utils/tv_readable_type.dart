import 'package:flutter/material.dart';
import 'package:enjogerere/services/tv_presentation.dart';

/// Bundled compact TV copy; artwork logos retain their original lettering.
TextStyle tvReadableType(BuildContext context,String binding,{double size=14,Color color=const Color(0xffd2d8df),FontWeight weight=FontWeight.w400})=>tvUiTextStyle(context,binding,TextStyle(fontFamily:'TvSans',fontSize:size,color:color,fontWeight:weight,height:1.18,letterSpacing:0));
