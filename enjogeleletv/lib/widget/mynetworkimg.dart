import 'package:shimmer/shimmer.dart';
import 'package:enjogerere/services/tv_presentation.dart';
import 'package:enjogerere/utils/tv_images.dart';
import 'package:flutter/material.dart';

/// Fixed-size, disk-cached artwork. Loading/error placeholders never own focus,
/// gate activation. Loading shimmer stays inside the poster bounds.
class MyNetworkImage extends StatefulWidget {
  final String imageUrl;
  final String? fallbackUrl;
  final double? imgHeight, imgWidth;
  final BoxShape? shape;
  final dynamic fit;
  const MyNetworkImage(
      {super.key,
      required this.imageUrl,
      this.fallbackUrl,
      required this.fit,
      this.shape,
      this.imgHeight,
      this.imgWidth});
  @override
  State<MyNetworkImage> createState() => _MyNetworkImageState();
}

class _MyNetworkImageState extends State<MyNetworkImage>
    with WidgetsBindingObserver {
  int _attempt = 0;
  bool _failed = false;
  bool _retrying = false;
  bool _observing = false;

  @override
  void didUpdateWidget(covariant MyNetworkImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl) {
      _attempt = 0;
      _failed = false;
      _retrying = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _failed) {
      _retry(widget.imageUrl);
    }
  }

  Future<void> _retry(String url) async {
    if (_retrying || _attempt >= 2) return;
    _retrying = true;
    final provider = _provider(url);
    await Future<void>.delayed(const Duration(milliseconds: 800));
    if (!mounted || widget.imageUrl != url) return;
    try {
      await provider.evict();
      await TvCachedArtworkProvider(url).cacheManager.removeFile(url);
    } catch (_) {
      // Keep the fallback visible if cache storage cannot be updated.
    }
    if (!mounted || widget.imageUrl != url) return;
    setState(() {
      _attempt++;
      _failed = false;
      _retrying = false;
    });
  }

  ImageProvider _provider(String url) => tvImageProvider(
    url,
    width: widget.imgWidth ?? 600,
    height: widget.imgHeight ?? 400,
    dpr: MediaQuery.devicePixelRatioOf(context),
  );

  @override
  void dispose() {
    if (_observing) WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Widget _placeholder() => DecoratedBox(
      decoration:const BoxDecoration(gradient:LinearGradient(colors:[Color(0xff1c2b3d),Color(0xff101c29)])),
      child: Center(
          child: Icon(
              widget.shape == BoxShape.circle
                  ? Icons.person_outline_rounded
                  : Icons.local_movies_outlined,
              color: Colors.white24,
              size: 28)));
  Widget _loading() {
    final surface = ColoredBox(key: const ValueKey('tv-poster-loading'), color: const Color(0xff142130));
    if (MediaQuery.disableAnimationsOf(context)) return surface;
    return Shimmer.fromColors(baseColor: const Color(0xff142130), highlightColor: const Color(0xff263c53), child: surface);
  }
  Widget _image(String url, {bool fallback = false}) {
    if (url.trim().isEmpty) {
      final alternate=widget.fallbackUrl?.trim() ?? '';
      return !fallback && alternate.isNotEmpty ? _image(alternate,fallback:true) : _placeholder();
    }
    return Image(
      key: ValueKey((url, _attempt)),
      image: _provider(url),
      fit: widget.fit,
      gaplessPlayback: false,
      filterQuality: FilterQuality.low,
      excludeFromSemantics: true,
      frameBuilder: (_, child, frame, sync) {
        return
          sync || frame != null ? (TvPresentationScope.of(context)?.artworkLoading=='card_first' ? TweenAnimationBuilder<double>(key:ValueKey('loaded-$url'),tween:Tween(begin:sync?1:0,end:1),duration:MediaQuery.disableAnimationsOf(context)?Duration.zero:const Duration(milliseconds:120),builder:(_,opacity,image)=>Opacity(opacity:opacity,child:image),child:child) : child) : (!fallback && widget.fallbackUrl?.isNotEmpty==true && widget.fallbackUrl!=url
            ? _image(widget.fallbackUrl!,fallback:true) : _loading());},
      errorBuilder: (_, __, ___) {
        if (!fallback && widget.imageUrl == url) {
          _failed = true;
          if (!_observing) {
            WidgetsBinding.instance.addObserver(this);
            _observing = true;
          }
          if (_attempt == 0) _retry(url);
        }
        return !fallback &&
              widget.fallbackUrl?.isNotEmpty == true &&
              widget.fallbackUrl != url
          ? _image(widget.fallbackUrl!, fallback: true)
          : _placeholder();},
    );
  }

  @override
  Widget build(BuildContext context) => SizedBox(
      width: widget.imgWidth,
      height: widget.imgHeight,
      child: widget.shape == BoxShape.circle
          ? ClipOval(child: _image(widget.imageUrl))
          : _image(widget.imageUrl));
}
