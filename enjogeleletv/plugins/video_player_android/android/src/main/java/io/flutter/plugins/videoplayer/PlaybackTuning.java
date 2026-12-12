package io.flutter.plugins.videoplayer;
import android.app.ActivityManager;
import android.content.Context;
import androidx.annotation.OptIn;
import androidx.media3.common.util.UnstableApi;
import androidx.media3.exoplayer.DefaultLoadControl;
@OptIn(markerClass = UnstableApi.class)
public final class PlaybackTuning {
  private PlaybackTuning() {}
  /** Byte-first ceilings bound compressed samples, not total process memory. */
  public static DefaultLoadControl loadControl(Context context, VideoPlayerOptions options) {
    ActivityManager am = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
    ActivityManager.MemoryInfo memory = new ActivityManager.MemoryInfo();
    if (am != null) am.getMemoryInfo(memory);
    boolean low = am == null || am.isLowRamDevice() || memory.totalMem <= 2L * 1024 * 1024 * 1024;
    int maxMs = Math.min(low ? 15000 : 60000, options.bufferMaxMs);
    int minMs = Math.min(maxMs, options.bufferMinMs);
    return new DefaultLoadControl.Builder()
      .setBufferDurationsMs(minMs, maxMs, Math.min(minMs, options.bufferStartMs), Math.min(minMs, options.bufferResumeMs))
      .setTargetBufferBytes(Math.min(low ? 8 * 1024 * 1024 : 32 * 1024 * 1024, options.bufferBytes))
      .setPrioritizeTimeOverSizeThresholds(false).setBackBuffer(0, false).build();
  }
  public static androidx.media3.common.MediaItem mediaItem(androidx.media3.common.MediaItem item, VideoPlayerOptions options) {
    if (options.licenseUri == null) return item;
    return item.buildUpon().setDrmConfiguration(new androidx.media3.common.MediaItem.DrmConfiguration.Builder(androidx.media3.common.C.WIDEVINE_UUID)
      .setLicenseUri(options.licenseUri).setLicenseRequestHeaders(options.licenseHeaders).build()).build();
  }
  public static androidx.media3.exoplayer.mediacodec.MediaCodecSelector codecSelector(boolean softwareOnly) {
    return (mime, secure, tunneling) -> {
      java.util.List<androidx.media3.exoplayer.mediacodec.MediaCodecInfo> codecs =
        new java.util.ArrayList<>(androidx.media3.exoplayer.mediacodec.MediaCodecUtil.getDecoderInfos(mime, secure, tunneling));
      if (softwareOnly) {
        java.util.Iterator<androidx.media3.exoplayer.mediacodec.MediaCodecInfo> iterator = codecs.iterator();
        while (iterator.hasNext()) if (!iterator.next().softwareOnly) iterator.remove();
      } else {
        java.util.Collections.sort(codecs, (a,b) -> Boolean.compare(b.hardwareAccelerated, a.hardwareAccelerated));
      }
      return codecs;
    };
  }
}
