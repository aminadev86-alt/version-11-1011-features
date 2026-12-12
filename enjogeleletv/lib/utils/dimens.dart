import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:enjogerere/utils/constant.dart';

class Dimens {
  // Dimentions START
  static double appBarHeight = 60;
  static double appBarTextSize = 20;
  static double textFieldHeight = 50;
  static double buttonHeight = 45;
  static double backBtnHeight = 15;
  static double backBtnWidth = 19;
  static double homeTabHeight = 53;
  static double widthSideMenu = 250;

  static double cardRadius = 6; // Updated from 4 for rounder modern corners
  static double widthPort = 150;
  static double heightPort = 200;
  static double widthLand = 170;
  static double heightLand = 120;
  static double widthSquare = 150;
  static double heightSquare = 150;

  static double widthContiPort = 115;
  static double heightContiPort = 155;
  static double widthContiLand = 150;
  static double heightContiLand = 100;
  static double widthContiSquare = 172;
  static double heightContiSquare = 172;

  static double widthCast = 110;
  static double heightCast = 165;
  static double widthCastWeb = 160;
  static double heightCastWeb = 220;

  static double widthLangGen = 120;
  static double heightLangGen = 120;

  static double heightWatchlist = 100;

  static double homeBanner = 250;
  static double homeWebBanner = 270;
  static double webBannerImgPr = 0.59; // Should be less than 1.0
  static double detailPoster = 250;
  static double detailWebPoster = 300;
  static double detailTabs = 50;
  static double featureSize = 50;
  static double featureIconSize = 20;
  static double featureWebSize = 30;
  static double featureIconWebSize = 13;
  static double epiPoster = 240;
  static double castCrewPoster = 525;
  static double channelPoster = 222;
  static double channelBanner = 250;
  static double channelWebBanner = 290;
  static double rentBanner = 103;

  static double minHeightSettings = 45;
  static double heightHistory = 70;

  static double minHtDialogContent = 42;
  static double dialogIconSize = 20;
  static double dialogButtonHeight = 48;

  static double widthPackage = 130;
  static double widthPackageWeb = 200;

  /* General TextSize from phone app */
  static double textExtraSmall = 10;
  static double textSmall = 12;
  static double textSmallMedium = 14;
  static double textMedium = 15;
  static double textSmallWeb = 15;
  static double textExtraSmallWeb = 14;
  static double textMediumWeb = 17;
  static double textSmallMediumWeb = 16;
  static double text16 = 16;
  static double text17 = 17;
  static double text18 = 18;
  static double text20 = 20;
  // Dimentions END

  static bool isBigScreen(BuildContext context) {
    return ((kIsWeb || Constant.isTV) &&
        MediaQuery.of(context).size.width > 840);
  }

  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < 600;

  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= 600 &&
      MediaQuery.of(context).size.width < 1100;

  static bool isWeb(BuildContext context) =>
      MediaQuery.of(context).size.width >= 1100;
}
