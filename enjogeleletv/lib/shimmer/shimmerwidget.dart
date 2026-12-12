// ignore_for_file: deprecated_member_use

import 'package:enjogerere/utils/color.dart';
import 'package:flutter/material.dart';
import 'package:shimmer_animation/shimmer_animation.dart';

class ShimmerWidget extends StatelessWidget {
  final double width;
  final double height;
  final ShapeBorder shapeBorder;
  final Color shimmerBgColor;

// Rectangular
  const ShimmerWidget.rectangular(
      {super.key,
      this.width = double.infinity,
      this.shimmerBgColor = secondaryBgColor,
      required this.height})
      : shapeBorder = const RoundedRectangleBorder();

// Circle
  const ShimmerWidget.circular({
    super.key,
    this.width = double.infinity,
    this.shimmerBgColor = secondaryBgColor,
    required this.height,
    this.shapeBorder = const CircleBorder(),
  });

// Round corner Container
  const ShimmerWidget.roundcorner({
    super.key,
    this.width = double.infinity,
    this.shimmerBgColor = secondaryBgColor,
    required this.height,
    this.shapeBorder = const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12))),
  });

// for line / text
  const ShimmerWidget.roundrectborder({
    super.key,
    this.width = double.infinity,
    this.shimmerBgColor = secondaryBgColor,
    required this.height,
    this.shapeBorder = const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12))),
  });

  @override
  Widget build(BuildContext context) => Shimmer(
        duration: const Duration(milliseconds: 1000),
        interval: const Duration(milliseconds: 1000),
        color: white.withOpacity(0.08),
        colorOpacity: 0.25,
        enabled: !MediaQuery.disableAnimationsOf(context),
        direction: const ShimmerDirection.fromLTRB(),
        child: Container(
          width: width,
          height: height,
          decoration: ShapeDecoration(
            color: shimmerBgColor,
            shape: shapeBorder,
          ),
        ),
      );
}
