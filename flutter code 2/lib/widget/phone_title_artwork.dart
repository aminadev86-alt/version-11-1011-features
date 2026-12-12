import 'package:flutter/material.dart';
import '../utils/constant.dart';

/// Phone-sized adaptation of the TV designed-title artwork contract.
/// The existing text title remains available when artwork is missing.
class PhoneTitleArtwork extends StatelessWidget {
  final int contentId;
  final String kind;
  final String title;
  final String? revision;
  final Widget textFallback;

  const PhoneTitleArtwork({
    super.key,
    required this.contentId,
    required this.kind,
    required this.title,
    required this.textFallback,
    this.revision,
  });

  @override
  Widget build(BuildContext context) {
    if (contentId <= 0 || (kind != 'movie' && kind != 'series')) {
      return textFallback;
    }
    final base = Uri.tryParse(Constant.baseUrl);
    if (base == null || base.scheme != 'https' || base.host.isEmpty) {
      return textFallback;
    }
    final path = '${base.path.endsWith('/') ? base.path : '${base.path}/'}designed-title/$kind/$contentId.png';
    final url = base.replace(
      path: path,
      queryParameters: {
        'art': 'designed2',
        if (revision != null && revision!.isNotEmpty) 'v': revision!,
      },
    );
    final width = MediaQuery.sizeOf(context).width * .70;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final logicalWidth = width.clamp(0.0, 300.0).toDouble();
    final decodeWidth = (logicalWidth * dpr).ceil().clamp(1, 1200);
    final decodeHeight = (76 * dpr).ceil().clamp(1, 304);
    return Semantics(
      label: title,
      header: true,
      child: Image.network(
        url.toString(),
        key: ValueKey('$kind:$contentId:${revision ?? ''}'),
        width: logicalWidth,
        cacheWidth: decodeWidth,
        cacheHeight: decodeHeight,
        height: 76,
        fit: BoxFit.contain,
        alignment: Alignment.centerLeft,
        gaplessPlayback: false,
        frameBuilder: (context, child, frame, synchronous) =>
            synchronous || frame != null ? child : textFallback,
        errorBuilder: (context, error, stackTrace) => textFallback,
      ),
    );
  }
}
