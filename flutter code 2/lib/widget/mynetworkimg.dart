import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'myimage.dart';

class MyNetworkImage extends StatefulWidget {
  const MyNetworkImage({
    super.key,
    required this.imageUrl,
    required this.fit,
    this.height,
    this.width,
  });

  final String imageUrl;
  final BoxFit? fit;
  final double? height;
  final double? width;

  @override
  State<MyNetworkImage> createState() => _MyNetworkImageState();
}

class _MyNetworkImageState extends State<MyNetworkImage>
    with WidgetsBindingObserver {
  int _attempt = 0;
  bool _retryPending = false;
  bool _failed = false;
  bool _observing = false;

  double? get width => widget.width;
  double? get height => widget.height;
  BoxFit? get fit => widget.fit;

  @override
  void didUpdateWidget(covariant MyNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _attempt = 0;
      _retryPending = false;
      _failed = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _failed && _attempt < 2) {
      _retry(widget.imageUrl.trim());
    }
  }

  Future<void> _retry(String url) async {
    if (_retryPending || _attempt >= 2) return;
    _retryPending = true;
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted || widget.imageUrl.trim() != url) return;
    try {
      if (kIsWeb) {
        await NetworkImage(url).evict();
      } else {
        await CachedNetworkImage.evictFromCache(url);
      }
    } catch (_) {
      // A fresh resolve can still succeed if cache eviction is unavailable.
    }
    if (!mounted || widget.imageUrl.trim() != url) return;
    setState(() {
      _retryPending = false;
      _failed = false;
      _attempt++;
    });
  }

  Widget _onError(String url) {
    _failed = true;
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }
    if (_attempt == 0) _retry(url);
    return _missingArtwork();
  }

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  int? _decodeSize(double? logicalSize, double pixelRatio) {
    if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) {
      return null;
    }
    final pixels = (logicalSize * pixelRatio).round();
    return pixels > 0 ? pixels : null;
  }

  Widget _missingArtwork() {
    final portrait = (height ?? 0) > (width ?? 0);
    return MyImage(
      width: width,
      height: height,
      imagePath: portrait ? 'no_image_port.png' : 'no_image_land.png',
      fit: portrait ? BoxFit.fitWidth : BoxFit.cover,
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.imageUrl.trim();
    if (url.isEmpty || url.contains('no_img')) return _missingArtwork();

    // Keep the loading surface quiet until the first decoded frame is ready.
    // The branded fallback is reserved for missing or failed artwork.
    const loading = ColoredBox(color: Color(0xFF142130));
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = _decodeSize(width, pixelRatio);
    final cacheHeight = _decodeSize(height, pixelRatio);

    return SizedBox(
      height: height,
      width: width,
      child: kIsWeb
          ? Image.network(
              url,
              key: ValueKey((url, _attempt)),
              fit: fit,
              cacheWidth: cacheWidth,
              cacheHeight: cacheHeight,
              frameBuilder: (context, child, frame, synchronous) =>
                  synchronous || frame != null ? child : loading,
              errorBuilder: (context, error, stackTrace) => _onError(url),
            )
          : CachedNetworkImage(
              key: ValueKey((url, _attempt)),
              imageUrl: url,
              fit: fit,
              memCacheWidth: cacheWidth,
              memCacheHeight: cacheHeight,
              placeholder: (context, url) => loading,
              errorWidget: (context, url, error) => _onError(url),
            ),
    );
  }
}
