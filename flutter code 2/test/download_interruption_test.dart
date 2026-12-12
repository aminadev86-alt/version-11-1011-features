import 'package:flutter_test/flutter_test.dart';
import '../lib/provider/videodownloadprovider.dart';

void main() {
  test('details distinguish active movies from episodes through processing', () {
    final provider = VideoDownloadProvider();
    provider.setCurrentDownload(123, isEpisode: true);
    provider.setDownloadProgress(95, 123);
    provider.setEncryptProgress(0.8);

    expect(provider.isActiveDownload(123, isEpisode: true), isTrue);
    expect(provider.isActiveDownload(123, isEpisode: false), isFalse);

    provider.completeDownload(123);
    expect(provider.isActiveDownload(123, isEpisode: true), isFalse);
  });

  test('failed transfer cannot leave a stale 89% progress state', () {
    final provider = VideoDownloadProvider();
    provider.setCurrentDownload(123);
    provider.setDownloadProgress(89, 123);
    provider.setEncryptProgress(0.4);
    provider.failDownload(123);

    expect(provider.itemId, isNull);
    expect(provider.loading, isFalse);
    expect(provider.dProgress, 0);
    expect(provider.encryptProgress, 0.0);
    expect(provider.progressForItem(123), isNull);
  });

  test('completed transfer is 100% and cannot leave stale item progress', () {
    final provider = VideoDownloadProvider();
    provider.setCurrentDownload(123);
    provider.setDownloadProgress(95, 123);
    provider.setEncryptProgress(0.8);
    provider.completeDownload(123);

    expect(provider.dProgress, 100);
    expect(provider.loading, isFalse);
    expect(provider.itemId, isNull);
    expect(provider.encryptProgress, 0.0);
    expect(provider.progressForItem(123), isNull);
  });

  test('older completion does not reset the newer active transfer', () {
    final provider = VideoDownloadProvider();
    provider.setCurrentDownload(456);
    provider.setDownloadProgress(50, 456);
    provider.completeDownload(123);

    expect(provider.itemId, 456);
    expect(provider.dProgress, 50);
    expect(provider.loading, isTrue);
    expect(provider.progressForItem(456), 50);
  });

  test('older failed download cannot reset a newer active transfer', () {
    final provider = VideoDownloadProvider();
    provider.setCurrentDownload(456);
    provider.setDownloadProgress(52, 456);
    provider.failDownload(123);

    expect(provider.itemId, 456);
    expect(provider.loading, isTrue);
    expect(provider.dProgress, 52);
    expect(provider.progressForItem(456), 52);
  });
}
