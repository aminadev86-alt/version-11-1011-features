import 'dart:math';

import 'package:enjogerere/utils/color.dart';
import 'package:enjogerere/utils/constant.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_locales/flutter_locales.dart';
import 'package:google_fonts/google_fonts.dart';

// ignore: must_be_immutable
class MyText extends StatelessWidget {
  String text;
  double? fontsizeNormal, fontsizeWeb, letterSpacing, wordSpace, decorationThickness;
  dynamic maxline, fontstyle, fontweight, textalign, multilanguage;
  Color? color;
  Color? decorationColor;
  TextDecoration? decoration;
  dynamic overflow;
  bool? withShaderMask;
  bool? isShadowText;

  MyText({
    super.key,
    required this.color,
    required this.text,
    this.fontsizeNormal,
    this.fontsizeWeb,
    double? letterSpacing,
    double? textSpace, // Support both names to avoid breaking changes
    this.wordSpace,
    this.maxline,
    this.multilanguage,
    this.overflow,
    this.textalign,
    this.fontweight,
    this.fontstyle,
    this.withShaderMask,
    this.isShadowText,
    this.decoration,
    this.decorationColor,
    this.decorationThickness,
  }) : letterSpacing = letterSpacing ?? textSpace;

  static dynamic getAdaptiveTextSize(BuildContext context, double value) {
    // 650 is screen height scaling base for TV/Web
    if (kIsWeb || Constant.isTV) {
      return (value / 650) *
          min(MediaQuery.of(context).size.height,
              MediaQuery.of(context).size.width);
    } else {
      return (value / 720 * MediaQuery.of(context).size.height);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double? rawSize = (kIsWeb || Constant.isTV) ? fontsizeWeb : fontsizeNormal;
    final double fontSizeVal = getAdaptiveTextSize(context, double.parse((rawSize ?? 14).toString()));

    TextStyle getTextStyle() {
      final base=TextStyle(
        fontSize: fontSizeVal,
        fontStyle: fontstyle,
        color: color,
        fontWeight: fontweight,
        letterSpacing: letterSpacing,
        wordSpacing: wordSpace,
        decoration: decoration,
        decorationColor: decorationColor,
        decorationThickness: decorationThickness,
        shadows: [
          if (isShadowText == true)
            const Shadow(
              color: Colors.black,
              offset: Offset(0.8, 0.8),
              blurRadius: 4,
            ),
        ],
      );
      return Constant.isTV?base.copyWith(fontFamily:'TvSans',height:1.18):GoogleFonts.inter(textStyle:base);
    }

    Widget buildTextWidget() {
      if (multilanguage == true) {
        return LocaleText(
          text,
          textAlign: textalign,
          overflow: overflow,
          maxLines: maxline,
          style: getTextStyle(),
        );
      } else {
        return Text(
          text,
          textAlign: textalign,
          overflow: overflow,
          maxLines: maxline,
          style: getTextStyle(),
        );
      }
    }

    if (withShaderMask == true) {
      return ShaderMask(
        shaderCallback: (bounds) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colorPrimary, colorPrimaryDark],
            tileMode: TileMode.mirror,
          ).createShader(
            Rect.fromLTWH(0, 0, bounds.width, bounds.height),
          );
        },
        child: buildTextWidget(),
      );
    }

    return buildTextWidget();
  }
}
