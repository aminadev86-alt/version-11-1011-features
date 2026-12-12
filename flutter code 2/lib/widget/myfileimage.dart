import 'dart:io';

import '../utils/color.dart';
import 'package:flutter/material.dart';

// ignore: must_be_immutable
class MyFileImage extends StatelessWidget {
  double? height;
  double? width;
  String? imagePath;
  String? fallbackImagePath;
  Color? color;
  dynamic fit;
  bool? withShaderMask;

  MyFileImage({
    super.key,
    this.width,
    this.height,
    required this.imagePath,
    this.fallbackImagePath,
    this.color,
    this.fit,
    this.withShaderMask,
  });

  @override
  Widget build(BuildContext context) {
    if (withShaderMask != null && withShaderMask == true) {
      return ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colorPrimaryDark, colorPrimary],
          ).createShader(
            Rect.fromLTWH(0, 0, bounds.width, bounds.height),
          );
        },
        child: Image.file(
          File(imagePath ?? ""),
          height: height,
          color: color,
          width: width,
          fit: fit,
          errorBuilder: (context, url, error) {
            return _fallbackImage();
          },
        ),
      );
    } else {
      return Image.file(
        File(imagePath ?? ""),
        height: height,
        color: color,
        width: width,
        fit: fit,
        errorBuilder: (context, url, error) {
          return _fallbackImage();
        },
      );
    }
  }

  Widget _fallbackImage() {
    final alternate = fallbackImagePath?.trim() ?? '';
    if (alternate.isNotEmpty && alternate != imagePath) {
      return Image.file(
        File(alternate),
        width: width,
        height: height,
        fit: fit ?? BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Image.asset(
    'assets/images/no_image_port.png',
    width: width,
    height: height,
    fit: BoxFit.cover,
  );
}
