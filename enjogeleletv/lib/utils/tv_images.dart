import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:enjogerere/services/tv_artwork_cache.dart';
import 'dart:async';
import 'dart:collection';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// Decoded dimensions must match between painting and prefetching.
/// A small set of decode keys is shared across shelves, focus heroes and routes.
Size tvDecodeSize(double width,double height,double dpr) {
  final w=(width.isFinite&&width>0?width:600)*dpr;
  final h=(height.isFinite&&height>0?height:400)*dpr;
  final ratio=width/(height>0?height:1);
  if(ratio>2.8)return const Size(640,192); // transparent title artwork
  if(ratio>=1.4) {
    if(w<=360&&h<=220)return const Size(320,180);
    if(w<=700&&h<=400)return const Size(640,360);
    return const Size(1280,720);
  }
  if(ratio>=.8&&ratio<=1.25)return w<=320&&h<=320?const Size(320,320):const Size(512,512);
  return w<=320&&h<=480?const Size(320,480):const Size(480,720);
}
ImageProvider tvImageProvider(String url,{required double width,required double height,required double dpr}) {
  final size=tvDecodeSize(width,height,dpr);
  return ResizeImage(TvCachedArtworkProvider(url),policy:ResizeImagePolicy.fit,
    width:size.width.toInt(),height:size.height.toInt());
}
/// Delay disk-manager creation until an uncached image is actually resolved.
/// Building cache keys and already-decoded frames must not perform platform IO.
class TvCachedArtworkProvider extends CachedNetworkImageProvider {
  const TvCachedArtworkProvider(super.url);
  @override BaseCacheManager get cacheManager=>kIsWeb?DefaultCacheManager():TvArtworkCache.instance;
}
String tvFirstArtwork(Iterable<String?> values)=>values.firstWhere(
  (value)=>value!=null&&value.trim().isNotEmpty,orElse:()=> '')!;

class TvImageSpec {
  final String url;
  final Size size;
  const TvImageSpec(this.url, this.size);
}

/// One speculative decode at a time; newer focus replaces queued work per owner.
/// UI input and activation never await this queue. Visible image loading remains
/// owned by Flutter's bounded image cache and CachedNetworkImage's disk cache.
class TvImagePreloader {
  static final Map<Object, Queue<_ImageWork>> _queues = {};
  static bool _running = false;
  static void cancel(Object owner) => _queues.remove(owner);
  static void warm(
      Object owner, BuildContext context, Iterable<TvImageSpec> images) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final urls = <String>{};
    final queue = Queue<_ImageWork>();
    for (final image in images) {
      if (queue.length == 4) break;
      final uri = Uri.tryParse(image.url);
      if (uri == null ||
          !uri.hasAuthority ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          !urls.add(image.url)) continue;
      queue.add(_ImageWork(
          tvImageProvider(image.url,
              width: image.size.width, height: image.size.height, dpr: dpr),
          createLocalImageConfiguration(context)));
    }
    if (!_queues.containsKey(owner) && _queues.length >= 4)
      _queues.remove(_queues.keys.first);
    _queues[owner] = queue;
    unawaited(_drain());
  }

  static Future<void> _drain() async {
    if (_running) return;
    _running = true;
    try {
      while (_queues.isNotEmpty) {
        final owner = _queues.keys.first;
        final queue = _queues[owner]!;
        if (queue.isEmpty) {
          _queues.remove(owner);
          continue;
        }
        final work = queue.removeFirst();
        final stream = work.provider.resolve(work.config);
        final done = Completer<void>();
        late ImageStreamListener listener;
        listener = ImageStreamListener((image, __) {
          image.dispose();
          if (!done.isCompleted) done.complete();
        }, onError: (Object _, StackTrace? __) {
          if (!done.isCompleted) done.complete();
        });
        stream.addListener(listener);
        try {
          await done.future.timeout(const Duration(seconds: 5));
        } on TimeoutException {
          /* Artwork remains a placeholder; input stays live. */
        } finally {
          stream.removeListener(listener);
        }
      }
    } finally {
      _running = false;
    }
  }
}

class _ImageWork {
  final ImageProvider provider;
  final ImageConfiguration config;
  _ImageWork(this.provider, this.config);
}
