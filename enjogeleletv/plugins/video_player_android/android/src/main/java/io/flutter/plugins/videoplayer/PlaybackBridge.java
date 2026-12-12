package io.flutter.plugins.videoplayer;

import android.app.ActivityManager;
import android.content.Context;
import android.media.MediaCodecInfo;
import android.media.MediaCodecList;
import android.os.Build;
import android.util.LongSparseArray;
import androidx.annotation.OptIn;
import androidx.media3.common.C;
import androidx.media3.common.Tracks;
import androidx.media3.common.TrackSelectionOverride;
import androidx.media3.common.util.UnstableApi;
import androidx.media3.exoplayer.DefaultLoadControl;
import androidx.media3.exoplayer.ExoPlayer;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.BinaryMessenger;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Optional, bounded extension to the existing video_player instance API. */
@OptIn(markerClass = UnstableApi.class)
final class PlaybackBridge implements MethodChannel.MethodCallHandler {
  private final MethodChannel channel;
  private final Context context;
  private final LongSparseArray<VideoPlayer> players;
  private final java.util.Map<String,VideoPlayerOptions> profiles;
  PlaybackBridge(Context context, BinaryMessenger messenger, LongSparseArray<VideoPlayer> players, java.util.Map<String,VideoPlayerOptions> profiles) {
    this.context = context; this.players = players; this.profiles = profiles;
    channel = new MethodChannel(messenger, "enjogerere/playback");
    channel.setMethodCallHandler(this);
  }
  void detach() { channel.setMethodCallHandler(null); }

  private static int bounded(Object value, int min, int max, int fallback) {
    if (!(value instanceof Number)) return fallback;
    long n = ((Number) value).longValue();
    return n >= min && n <= max ? (int) n : fallback;
  }
  @Override public void onMethodCall(MethodCall call, MethodChannel.Result result) {
    try {
      if (call.method.equals("reserve_profile")) {
        java.util.Iterator<VideoPlayerOptions> iterator = profiles.values().iterator();
        while (iterator.hasNext()) if (iterator.next().expiresMs < android.os.SystemClock.elapsedRealtime()) iterator.remove();
        if (profiles.size() >= 8) { result.error("PROFILE_LIMIT", "Too many pending players", null); return; }
        VideoPlayerOptions o = new VideoPlayerOptions();
        o.mediaSessionEnabled = Boolean.TRUE.equals(call.argument("media_session"));
        o.softwareOnly = Boolean.TRUE.equals(call.argument("software_only"));
        String license = call.argument("license_uri");
        if (license != null) {
          android.net.Uri uri = android.net.Uri.parse(license);
          if (!"https".equals(uri.getScheme()) || uri.getHost() == null || uri.getUserInfo() != null || license.length() > 4096) throw new IllegalArgumentException();
          o.licenseUri = license;
          java.util.Map<String,String> headers = call.argument("license_headers");
          if (headers != null && headers.size() <= 16) o.licenseHeaders.putAll(headers);
        }
        o.maxBitrate = bounded(call.argument("max_bitrate"), 0, 20000000, 0);
        o.maxHeight = bounded(call.argument("max_height"), 0, 2160, 0);
        o.bufferMinMs = bounded(call.argument("buffer_min_ms"), 1000, 30000, 5000);
        o.bufferMaxMs = bounded(call.argument("buffer_max_ms"), 1000, 60000, 15000);
        o.bufferStartMs = bounded(call.argument("buffer_start_ms"), 250, 5000, 750);
        o.bufferResumeMs = bounded(call.argument("buffer_resume_ms"), 250, 10000, 1500);
        o.bufferBytes = bounded(call.argument("buffer_bytes"), 2097152, 33554432, 16777216);
        o.connectTimeoutMs = bounded(call.argument("connect_timeout_ms"), 1000, 30000, 15000);
        o.readTimeoutMs = bounded(call.argument("receive_timeout_ms"), 1000, 60000, 30000);
        o.expiresMs = android.os.SystemClock.elapsedRealtime() + 30000;
        String token = java.util.UUID.randomUUID().toString(); profiles.put(token, o);
        result.success(token); return;
      }
      if (call.method.equals("capabilities")) { result.success(capabilities()); return; }
      Number id = call.argument("player_id");
      VideoPlayer wrapper = id == null ? null : players.get(id.longValue());
      if (wrapper == null) { result.error("PLAYER_GONE", "Playback session ended", null); return; }
      ExoPlayer p = wrapper.getExoPlayer();
      switch (call.method) {
        case "foreground": {
          if (Boolean.TRUE.equals(call.argument("foreground"))) wrapper.enableMediaSession(context);
          else { wrapper.disableMediaSession(); p.pause(); }
          result.success(null); break;
        }
        case "configure": {
          int bitrate = bounded(call.argument("max_bitrate"), 0, 20000000, 0);
          int height = bounded(call.argument("max_height"), 0, 2160, 0);
          androidx.media3.common.TrackSelectionParameters.Builder builder = p.getTrackSelectionParameters().buildUpon()
            .setMaxVideoBitrate(bitrate == 0 ? Integer.MAX_VALUE : bitrate)
            .setMaxVideoSize(Integer.MAX_VALUE, height == 0 ? Integer.MAX_VALUE : height)
            .setTrackTypeDisabled(C.TRACK_TYPE_TEXT, Boolean.FALSE.equals(call.argument("subtitles_enabled")));
          String audio = call.argument("audio_language"), text = call.argument("subtitle_language");
          if (audio != null && audio.matches("[a-zA-Z0-9_-]{1,35}")) builder.setPreferredAudioLanguage(audio);
          if (text != null && text.matches("[a-zA-Z0-9_-]{1,35}")) builder.setPreferredTextLanguage(text);
          wrapper.setVideoCaps(bitrate, height);
          p.setTrackSelectionParameters(builder.clearOverridesOfType(C.TRACK_TYPE_VIDEO).build()); result.success(null); break;
        }
        case "tracks": {
          List<Map<String,Object>> tracks = new ArrayList<>();
          Tracks current = p.getCurrentTracks();
          for (int g = 0; g < current.getGroups().size() && tracks.size() < 128; g++) {
            Tracks.Group group = current.getGroups().get(g);
            for (int t = 0; t < group.length && tracks.size() < 128; t++) {
              androidx.media3.common.Format f = group.getTrackFormat(t);
              Map<String,Object> item = new HashMap<>();
              item.put("group", g); item.put("track", t); item.put("type", group.getType());
              item.put("language", f.language == null ? "und" : f.language);
              item.put("label", f.label == null ? "" : f.label.substring(0, Math.min(80, f.label.length())));
              item.put("selected", group.isTrackSelected(t)); item.put("supported", group.isTrackSupported(t));
              item.put("bitrate", f.bitrate); item.put("height", f.height); tracks.add(item);
            }
          }
          result.success(tracks); break;
        }
        case "select_track": {
          int g = bounded(call.argument("group"), 0, 127, -1);
          int t = bounded(call.argument("track"), 0, 127, -1);
          Tracks current = p.getCurrentTracks();
          if (g < 0 || g >= current.getGroups().size()) throw new IllegalArgumentException();
          Tracks.Group group = current.getGroups().get(g);
          if (t < 0 || t >= group.length || !group.isTrackSupported(t) || (group.getType() == C.TRACK_TYPE_VIDEO && !wrapper.withinVideoCaps(group.getTrackFormat(t)))) throw new IllegalArgumentException();
          p.setTrackSelectionParameters(p.getTrackSelectionParameters().buildUpon()
            .setTrackTypeDisabled(group.getType(), false)
            .setOverrideForType(new TrackSelectionOverride(group.getMediaTrackGroup(), t)).build());
          result.success(null); break;
        }
        case "auto_quality": {
          p.setTrackSelectionParameters(p.getTrackSelectionParameters().buildUpon().clearOverridesOfType(C.TRACK_TYPE_VIDEO).build());
          result.success(null); break;
        }
        case "enable_subtitles": {
          p.setTrackSelectionParameters(p.getTrackSelectionParameters().buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_TEXT, false).build());
          result.success(null); break;
        }
        case "disable_subtitles": {
          p.setTrackSelectionParameters(p.getTrackSelectionParameters().buildUpon().setTrackTypeDisabled(C.TRACK_TYPE_TEXT, true).build());
          wrapper.clearCaptions(); result.success(null); break;
        }
        case "captions": result.success(wrapper.captions()); break;
        case "external_subtitle": {
          String url = call.argument("url"), kind = call.argument("format");
          android.net.Uri uri = url == null ? null : android.net.Uri.parse(url);
          if (uri == null || !"https".equals(uri.getScheme()) || uri.getHost() == null || uri.getUserInfo() != null) throw new IllegalArgumentException();
          String mime = "vtt".equals(kind) ? "text/vtt" : ("ass".equals(kind) || "ssa".equals(kind)) ? "text/x-ssa" : "srt".equals(kind) ? "application/x-subrip" : null;
          if (mime == null || p.getCurrentMediaItem() == null) throw new IllegalArgumentException();
          androidx.media3.common.MediaItem.SubtitleConfiguration subtitle = new androidx.media3.common.MediaItem.SubtitleConfiguration.Builder(uri)
            .setMimeType(mime).setSelectionFlags(C.SELECTION_FLAG_DEFAULT).build();
          long position = p.getCurrentPosition(); boolean play = p.getPlayWhenReady();
          androidx.media3.common.MediaItem item = p.getCurrentMediaItem().buildUpon()
            .setSubtitleConfigurations(java.util.Collections.singletonList(subtitle)).build();
          p.setMediaItem(item, position); p.prepare(); p.setPlayWhenReady(play);
          result.success(null); break;
        }
        case "metrics": result.success(wrapper.playbackMetrics()); break;
        default: result.notImplemented();
      }
    } catch (IllegalArgumentException e) { result.error("INVALID_OPTION", "Unsupported player option", null); }
      catch (RuntimeException e) { result.error("PLAYER_UNAVAILABLE", "Player option unavailable", null); }
  }
  private Map<String,Object> capabilities() {
    Map<String,Object> data = new HashMap<>();
    ActivityManager am = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
    data.put("low_ram", am == null || am.isLowRamDevice());
    data.put("api_level", Build.VERSION.SDK_INT);
    ActivityManager.MemoryInfo memory = new ActivityManager.MemoryInfo();
    if (am != null) { am.getMemoryInfo(memory); data.put("ram_mb", memory.totalMem / 1048576); }
    List<Integer> hdrTypes = new ArrayList<>();
    if (Build.VERSION.SDK_INT >= 24) {
      android.hardware.display.DisplayManager dm = (android.hardware.display.DisplayManager) context.getSystemService(Context.DISPLAY_SERVICE);
      android.view.Display display = dm == null ? null : dm.getDisplay(android.view.Display.DEFAULT_DISPLAY);
      if (display != null) for (int type : display.getHdrCapabilities().getSupportedHdrTypes()) hdrTypes.add(type);
    }
    data.put("hdr_types", hdrTypes);
    List<Map<String,Object>> codecs = new ArrayList<>();
    String[] types = {"video/avc", "video/hevc", "video/dolby-vision", "audio/mp4a-latm", "audio/ac3", "audio/eac3", "audio/vnd.dts"};
    for (MediaCodecInfo info : new MediaCodecList(MediaCodecList.REGULAR_CODECS).getCodecInfos()) {
      if (info.isEncoder()) continue;
      for (String type : info.getSupportedTypes()) {
        boolean relevant = false; for (String wanted : types) if (wanted.equals(type)) relevant = true;
        if (!relevant || codecs.size() >= 64) continue;
        try {
          Map<String,Object> codec = new HashMap<>(); codec.put("mime", type);
          codec.put("name", info.getName());
          // Before API 29 do not guess hardware status from vendor names.
          codec.put("hardware", Build.VERSION.SDK_INT >= 29 ? info.isHardwareAccelerated() : null);
          MediaCodecInfo.CodecCapabilities caps = info.getCapabilitiesForType(type);
          List<Map<String,Integer>> profiles = new ArrayList<>();
          for (MediaCodecInfo.CodecProfileLevel pl : caps.profileLevels) {
            if (profiles.size() >= 32) break;
            Map<String,Integer> pair = new HashMap<>(); pair.put("profile", pl.profile); pair.put("level", pl.level); profiles.add(pair);
          }
          codec.put("profiles", profiles); codecs.add(codec);
        } catch (RuntimeException ignored) { /* Broken vendor capability entry. */ }
      }
    }
    data.put("codecs", codecs); return data;
  }
}
