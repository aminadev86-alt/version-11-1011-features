/// Server-issued download entitlements. This model does not grant access.
/// A missing, expired, or malformed policy is always treated as denied.
class DownloadEntitlement {
  const DownloadEntitlement({
    required this.expiresAt,
    required this.weeklyLimitBytes,
    required this.weeklyUsedBytes,
    required this.maxQualityHeight,
    required this.maxConcurrentTransfers,
    required this.allowSequential,
    required this.allowExport,
    required this.allowOfflinePlayback,
  });

  final DateTime expiresAt;
  final int weeklyLimitBytes;
  final int weeklyUsedBytes;
  final int maxQualityHeight;
  final int maxConcurrentTransfers;
  final bool allowSequential;
  final bool allowExport;
  final bool allowOfflinePlayback;

  int get remainingBytes => weeklyLimitBytes > weeklyUsedBytes
      ? weeklyLimitBytes - weeklyUsedBytes
      : 0;

  bool get valid => DateTime.now().isBefore(expiresAt) &&
      weeklyLimitBytes >= 0 && weeklyUsedBytes >= 0 &&
      weeklyUsedBytes <= weeklyLimitBytes &&
      maxConcurrentTransfers > 0;

  bool canDownload({required int expectedBytes, required int qualityHeight,
      required bool sequential}) {
    return valid && allowOfflinePlayback && expectedBytes > 0 &&
        expectedBytes <= remainingBytes &&
        qualityHeight > 0 && qualityHeight <= maxQualityHeight &&
        (!sequential || allowSequential);
  }

  bool get canExport => valid && allowExport;

  static DownloadEntitlement? fromServerJson(Map<String, dynamic> json) {
    try {
      final expiry = DateTime.parse(json['expires_at'] as String).toUtc();
      final limit = json['weekly_limit_bytes'] as int;
      final used = json['weekly_used_bytes'] as int;
      final quality = json['max_quality_height'] as int;
      final concurrent = json['max_concurrent_transfers'] as int;
      if (limit < 0 || used < 0 || used > limit || quality <= 0 || concurrent < 1) return null;
      return DownloadEntitlement(
        expiresAt: expiry,
        weeklyLimitBytes: limit,
        weeklyUsedBytes: used,
        maxQualityHeight: quality,
        maxConcurrentTransfers: concurrent,
        allowSequential: json['allow_sequential'] == true,
        allowExport: json['allow_export'] == true,
        allowOfflinePlayback: json['allow_offline_playback'] == true,
      );
    } catch (_) {
      return null;
    }
  }
}
