import 'package:enjogerere/model/qualitymodel.dart';
import 'package:enjogerere/services/tv_startup_quality.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  final qualities = [for(final h in [320,480,720,1080,2160]) QualityModel('${h}p','https://fixture.invalid/$h.mp4')];
  test('1080p display does not start from the first 320p catalogue source', () {
    expect(tvStartupQuality(qualities, displayHeight:1080)?.qualityName,'1080p');
  });
  test('720p panel and device policy cap are respected', () {
    expect(tvStartupQuality(qualities, displayHeight:720)?.qualityName,'720p');
    expect(tvStartupQuality(qualities, displayHeight:2160,maxHeight:720)?.qualityName,'720p');
  });
  test('an adaptive Auto source keeps native adaptation', () {
    final auto=QualityModel('Auto','https://fixture.invalid/master.m3u8');
    expect(tvStartupQuality([...qualities,auto],displayHeight:1080),same(auto));
  });
  test('no known rendition below a hard policy cap is rejected', () {
    expect(tvStartupQuality([qualities.last],displayHeight:1080,maxHeight:720),isNull);
  });
}
