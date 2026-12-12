// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

package io.flutter.plugins.videoplayer;

public class VideoPlayerOptions {
  public boolean mixWithOthers;
  public boolean mediaSessionEnabled = false;
  public boolean softwareOnly = false;
  public int maxBitrate = 0, maxHeight = 0;
  public int bufferMinMs = 5000, bufferMaxMs = 15000, bufferStartMs = 750, bufferResumeMs = 1500;
  public int bufferBytes = 16 * 1024 * 1024, connectTimeoutMs = 15000, readTimeoutMs = 30000;
  public long expiresMs;
  public String licenseUri;
  public java.util.Map<String,String> licenseHeaders = new java.util.HashMap<>();
}

