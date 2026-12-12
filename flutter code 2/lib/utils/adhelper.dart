import 'package:flutter/material.dart';

class AdHelper {
  static Future<void> getAds(BuildContext context) async {}

  static Future<void> initGoogleMobileAds() async {}

  static void checkAndShowAds({
    required BuildContext context,
    required VoidCallback onAdComplete,
    required String buttonKey,
    required String adType,
    bool alwaysShowAd = false,
    bool showOnByClick = false,
  }) {
    onAdComplete();
  }
}

class SmartBannerAd extends StatelessWidget {
  final bool? isSpacing;
  final double? bottomSpace, topSpace;
  const SmartBannerAd({
    super.key,
    this.isSpacing,
    this.bottomSpace,
    this.topSpace,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}