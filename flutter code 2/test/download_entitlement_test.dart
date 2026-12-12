import 'package:flutter_test/flutter_test.dart';
import '../lib/model/download_entitlement.dart';

void main() {
  Map<String, dynamic> policy() => {
    'expires_at': DateTime.now().toUtc().add(const Duration(days: 1)).toIso8601String(),
    'weekly_limit_bytes': 50000000000,
    'weekly_used_bytes': 10000000000,
    'max_quality_height': 1080,
    'max_concurrent_transfers': 1,
    'allow_sequential': true,
    'allow_export': false,
    'allow_offline_playback': true,
  };

  test('weekly byte quota and HD limits are enforced', () {
    final entitlement = DownloadEntitlement.fromServerJson(policy())!;
    expect(entitlement.remainingBytes, 40000000000);
    expect(entitlement.canDownload(expectedBytes: 40000000000,
      qualityHeight: 1080, sequential: true), isTrue);
    expect(entitlement.canDownload(expectedBytes: 40000000001,
      qualityHeight: 1080, sequential: true), isFalse);
    expect(entitlement.canDownload(expectedBytes: 100,
      qualityHeight: 2160, sequential: false), isFalse);
    expect(entitlement.canExport, isFalse);
  });

  test('expired or missing policy denies access', () {
    final p = policy()..['expires_at'] = '2020-01-01T00:00:00Z';
    final entitlement = DownloadEntitlement.fromServerJson(p)!;
    expect(entitlement.canDownload(expectedBytes: 100,
      qualityHeight: 480, sequential: false), isFalse);
    expect(DownloadEntitlement.fromServerJson({'weekly_limit_bytes': 5}), isNull);
  });

  test('server policy with usage exceeding quota is rejected', () {
    final p = policy()..['weekly_used_bytes'] = 50000000001;
    expect(DownloadEntitlement.fromServerJson(p), isNull);
  });

  test('daily or unentitled account cannot download', () {
    final p = policy()..['allow_offline_playback'] = false;
    final entitlement = DownloadEntitlement.fromServerJson(p)!;
    expect(entitlement.canDownload(
      expectedBytes: 100, qualityHeight: 480, sequential: false), isFalse);
  });

  test('zero quality limit cannot create an entitlement', () {
    final p = policy()..['max_quality_height'] = 0;
    expect(DownloadEntitlement.fromServerJson(p), isNull);
  });

  test('sequential and export rights are separate', () {
    final p = policy()
      ..['allow_sequential'] = false
      ..['allow_export'] = true;
    final entitlement = DownloadEntitlement.fromServerJson(p)!;
    expect(entitlement.canDownload(expectedBytes: 100,
      qualityHeight: 720, sequential: true), isFalse);
    expect(entitlement.canDownload(expectedBytes: 100,
      qualityHeight: 720, sequential: false), isTrue);
    expect(entitlement.canExport, isTrue);
  });
}
