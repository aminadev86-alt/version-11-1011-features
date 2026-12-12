// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

package io.flutter.plugins.videoplayer.platformview;

import android.content.Context;
import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.annotation.VisibleForTesting;
import androidx.media3.common.MediaItem;
import androidx.media3.common.util.UnstableApi;
import androidx.media3.exoplayer.ExoPlayer;
import io.flutter.plugins.videoplayer.ExoPlayerEventListener;
import io.flutter.plugins.videoplayer.VideoAsset;
import io.flutter.plugins.videoplayer.VideoPlayer;
import io.flutter.plugins.videoplayer.VideoPlayerCallbacks;
import io.flutter.plugins.videoplayer.VideoPlayerOptions;
import io.flutter.view.TextureRegistry.SurfaceProducer;

/**
 * A subclass of {@link VideoPlayer} that adds functionality related to platform view as a way of
 * displaying the video in the app.
 */
public class PlatformViewVideoPlayer extends VideoPlayer {
  // TODO: Migrate to stable API, see https://github.com/flutter/flutter/issues/147039.
  @UnstableApi
  @VisibleForTesting
  public PlatformViewVideoPlayer(
      @NonNull VideoPlayerCallbacks events,
      @NonNull MediaItem mediaItem,
      @NonNull VideoPlayerOptions options,
      @NonNull ExoPlayerProvider exoPlayerProvider) {
    super(events, mediaItem, options, /* surfaceProducer */ null, exoPlayerProvider);
  }

  /**
   * Creates a platform view video player.
   *
   * @param context application context.
   * @param events event callbacks.
   * @param asset asset to play.
   * @param options options for playback.
   * @return a video player instance.
   */
  // TODO: Migrate to stable API, see https://github.com/flutter/flutter/issues/147039.
  @UnstableApi
  @NonNull
  public static PlatformViewVideoPlayer create(
      @NonNull Context context,
      @NonNull VideoPlayerCallbacks events,
      @NonNull VideoAsset asset,
      @NonNull VideoPlayerOptions options) {
    PlatformViewVideoPlayer player = new PlatformViewVideoPlayer(
        events,
        io.flutter.plugins.videoplayer.PlaybackTuning.mediaItem(asset.getMediaItem(), options),
        options,
        () -> {
          androidx.media3.exoplayer.DefaultRenderersFactory renderersFactory =
              new androidx.media3.exoplayer.DefaultRenderersFactory(context)
                  .setEnableDecoderFallback(true)
                  .setMediaCodecSelector(io.flutter.plugins.videoplayer.PlaybackTuning.codecSelector(options.softwareOnly))
                  .setExtensionRendererMode(
                      androidx.media3.exoplayer.DefaultRenderersFactory.EXTENSION_RENDERER_MODE_ON);
          androidx.media3.exoplayer.trackselection.DefaultTrackSelector trackSelector =
              new androidx.media3.exoplayer.trackselection.DefaultTrackSelector(context);
          trackSelector.setParameters(trackSelector.buildUponParameters()
            .setExceedVideoConstraintsIfNecessary(false)
            .setMaxVideoBitrate(options.maxBitrate == 0 ? Integer.MAX_VALUE : options.maxBitrate)
            .setMaxVideoSize(Integer.MAX_VALUE, options.maxHeight == 0 ? Integer.MAX_VALUE : options.maxHeight));
          ExoPlayer.Builder builder =
              new ExoPlayer.Builder(context, renderersFactory)
                  .setTrackSelector(trackSelector)
                  .setBandwidthMeter(new androidx.media3.exoplayer.upstream.DefaultBandwidthMeter.Builder(context).setInitialBitrateEstimate(800000).build())
                  .setLoadControl(io.flutter.plugins.videoplayer.PlaybackTuning.loadControl(context, options))
                  .setMediaSourceFactory(asset.getMediaSourceFactory(context, options));
          return builder.build();
        });
    if (options.mediaSessionEnabled) player.enableMediaSession(context);
    return player;
  }

  @NonNull
  @Override
  protected ExoPlayerEventListener createExoPlayerEventListener(
      @NonNull ExoPlayer exoPlayer, @Nullable SurfaceProducer surfaceProducer) {
    return new PlatformViewExoPlayerEventListener(exoPlayer, videoPlayerEvents);
  }
}

